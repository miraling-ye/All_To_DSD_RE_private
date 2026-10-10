// ---------------------------------------------------------------------------
// Local web UI for flac2dsf.  Minimal HTTP/1.1 server on 127.0.0.1, single
// page UI embedded in the binary.  Two sources are supported:
//
//   * upload  : the browser POSTs the raw file bytes (application/octet-stream)
//   * folder  : when the server was started with --dir, the UI can also list and
//               convert files from that folder in place (no upload)
//
// Only binds to the loopback interface.
// ---------------------------------------------------------------------------
#include "f2d.h"

#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include "wpath.h"

// psapi: the peak-working-set probe.  dbghelp: symbolising the crash report.
// Both are in the import library of every modern Windows SDK.
#include <psapi.h>
#include <dbghelp.h>

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <mutex>
#include <memory>
#include <thread>
#include <atomic>
#include <chrono>
#include <algorithm>

#pragma comment(lib, "ws2_32.lib")

namespace {

const char* kUI = R"HTML(<!DOCTYPE html>
<html lang="zh-CN"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>flac2dsf &middot; FLAC &rarr; DSF</title>
<style>
:root{--bg:#0d1117;--panel:#161b22;--panel2:#1c2430;--line:#263041;--fg:#e6edf3;
      --dim:#8b98a9;--acc:#4c9aff;--acc2:#2f6fdc;--ok:#3fb950;--warn:#d29922;--err:#f85149;--mono:ui-monospace,SFMono-Regular,Consolas,monospace}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font:14px/1.55 -apple-system,BlinkMacSystemFont,"Segoe UI","Microsoft YaHei",sans-serif}
a{color:var(--acc);text-decoration:none}
.wrap{max-width:1080px;margin:0 auto;padding:24px 20px 64px}
header{display:flex;align-items:baseline;gap:14px;flex-wrap:wrap;margin-bottom:20px}
h1{font-size:21px;margin:0;letter-spacing:.3px}
h1 span{color:var(--acc)}
.sub{color:var(--dim);font-size:12.5px}
.tag{font:11px/1 var(--mono);color:var(--dim);border:1px solid var(--line);border-radius:99px;padding:5px 9px}
.card{background:var(--panel);border:1px solid var(--line);border-radius:12px;padding:18px;margin-bottom:16px}
.btn{background:#182231;color:#cfe0f5;border:1px solid var(--line);
     border-radius:8px;padding:6px 12px;font-size:12.5px;cursor:pointer;}
.btn:hover{border-color:var(--acc);color:#fff;background:#1d2b3d}
.btn:active{background:#16243a}
.row .note{margin-top:6px}
.drop{border:2px dashed var(--line);border-radius:12px;padding:34px 20px;text-align:center;cursor:pointer;
      transition:.15s;background:linear-gradient(180deg,#141a22,#11161d)}
.drop:hover{border-color:var(--acc2);background:#151d29}
.drop.over{border-color:var(--acc);background:#16243a}
.drop .big{font-size:16px;margin-bottom:6px}
.drop .hint{color:var(--dim);font-size:12.5px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:14px}
label{display:block;font-size:11.5px;color:var(--dim);margin-bottom:5px;letter-spacing:.4px;text-transform:uppercase}
select,input{width:100%;background:var(--panel2);color:var(--fg);border:1px solid var(--line);
      border-radius:8px;padding:8px 10px;font:13px/1.3 var(--mono);outline:none}
select:focus,input:focus{border-color:var(--acc2)}
.note{color:var(--dim);font-size:11.5px;margin-top:6px}
.row{display:flex;gap:10px;align-items:center;flex-wrap:wrap;margin-top:16px}
button{background:var(--acc);color:#fff;border:0;border-radius:8px;padding:9px 16px;font-size:13.5px;
      cursor:pointer;font-weight:600}
button:hover{background:var(--acc2)}
button.ghost{background:transparent;border:1px solid var(--line);color:var(--fg);font-weight:400}
button.ghost:hover{border-color:var(--acc2);background:#16202d}
button:disabled{opacity:.45;cursor:not-allowed}
table{width:100%;border-collapse:collapse;font-size:13px}
th,td{text-align:left;padding:9px 8px;border-bottom:1px solid var(--line);vertical-align:middle}
th{color:var(--dim);font-size:11.5px;text-transform:uppercase;letter-spacing:.4px;font-weight:600}
td.n{font-family:var(--mono);font-size:12px;color:var(--dim);white-space:nowrap}
.bar{height:6px;background:var(--panel2);border-radius:99px;overflow:hidden;min-width:120px}
.bar>i{display:block;height:100%;background:var(--acc);width:0;transition:width .18s}
.st{font-family:var(--mono);font-size:12px;white-space:nowrap}
.st.run{color:var(--acc)} .st.ok{color:var(--ok)} .st.err{color:var(--err)} .st.wait{color:var(--dim)}
details{margin-top:6px}
summary{cursor:pointer;color:var(--acc);font-size:13px}
table.kv td:first-child{color:var(--dim);font-family:var(--mono);font-size:12px;width:280px;white-space:pre}
code{font-family:var(--mono);font-size:12px;background:var(--panel2);padding:1px 5px;border-radius:4px;color:#9ecbff}
.hide{display:none!important}
#dirsec{margin-top:14px;border-top:1px solid var(--line);padding-top:14px}
.foot{color:var(--dim);font-size:11.5px;text-align:center;margin-top:28px;line-height:1.8}
</style></head><body>
<div class="wrap">
<header>
  <h1>flac<span>2</span>dsf</h1>
  <div class="sub">FLAC / PCM &rarr; DSF &nbsp;&middot;&nbsp; 1-bit DSD converter, FiiO JM21 &ldquo;All To DSD&rdquo; DSP core</div>
  <div style="flex:1"></div>
  <div class="tag" id="tagmode">DSD64</div>
</header>

<div class="card">
  <div class="drop" id="drop">
    <div class="big">拖入 FLAC / WAV，或点击选择</div>
    <div class="hint">可多选 &middot; 转换在本机完成，音频不会离开这台电脑</div>
  </div>
  <input type="file" id="file" multiple accept=".flac,.wav,.wave,.aif,.aiff,.aifc,.w64,.rf64,.caf,.m4a,.mp4,.aac,.mp3,.ogg,.opus,.wma,.ape,.wv" class="hide">

  <div class="grid" style="margin-top:18px">
    <div><label>DSD 速率</label>
      <select id="rate">
        <option value="64">DSD64 &middot; 2.8224 MHz</option>
        <option value="128">DSD128 &middot; 5.6448 MHz</option>
        <option value="256" selected>DSD256 &middot; 11.2896 MHz</option>
        <option value="512">DSD512 &middot; 22.5792 MHz</option>
      </select></div>
    <div><label>噪声整形阶数</label>
      <select id="shaper">
        <option value="4" selected>4 阶（出厂默认）</option>
        <option value="6">6 阶（shaper id 1）</option>
        <option value="8">8 阶（shaper id 0）</option>
        <option value="2">2 阶</option>
        <option value="3">3 阶</option>
      </select><div class="note">= 误差反馈抽头数</div></div>
    <div><label>积分器泄漏</label>
      <input id="leak" type="number" step="0.01" min="0.01" max="1" value="0.60">
      <div class="note">1.0 = 飞傲原始系数（数值不稳定）</div></div>
    <div><label>每相抽头</label>
      <input id="taps" type="number" step="1" min="4" max="256" value="16">
      <div class="note" id="proto">1024 抽头原型</div></div>
    <div><label>Δ 增益 (dB)</label>
      <input id="gain" type="number" step="0.5" value="-3">
      <div class="note">默认 -3 dB：滤波过冲约 1.9 dB，0 dB 会让瞬态压过 1-bit 级产生爆破音</div></div>
    <div><label>TPDF 抖动（LSB）</label>
      <input id="dither" type="number" step="0.05" min="0" max="4" value="0.05">
      <div class="note">1 LSB = 量化步长 2.0；每 1 LSB 约损失 6 dB 带内 SFSR，实测 0.05 最优</div></div>
  </div>

  <div class="row" style="margin-top:10px">
    <label class="chk"><input id="jm21" type="checkbox"> <b>JM21 真实路径 (--jm21)</b> — 已与固件逐字节对拍（RE doc &sect;86/87/91）</label>
    <label>shaper 档位
      <select id="jm21mode">
        <option value="0" selected>mode 0 &middot; 8 抽头（设备 level&lt;2 默认）</option>
        <option value="1">mode 1 &middot; 6 抽头（核心回归）</option>
        <option value="2">mode 2 &middot; 4 抽头（设备 level&ge;2）</option>
      </select></label>
  </div>

  <div class="row" style="margin-top:12px">
    <label style="min-width:96px">参数预设</label>
    <button type="button" class="btn" data-preset="listen">推荐听感</button>
    <button type="button" class="btn" data-preset="jm21l0">JM21 DSD64</button>
    <button type="button" class="btn" data-preset="jm21l2">JM21 DSD256</button>
    <button type="button" class="btn" data-preset="clean">最低失真</button>
    <div class="note" id="presetNote" style="flex-basis:100%"></div>
    <div class="note" id="chainNote" style="flex-basis:100%;color:var(--acc2)"></div>
  </div>

  <div class="row">
    <label class="chk"><input id="compat" type="checkbox"> 兼容：<code>data</code> 块长度只写净荷</label>
    <label class="chk"><input id="planar" type="checkbox"> 兼容：声道按平面排列（非按帧交织）</label>
  </div>

  <div class="row">
    <label class="chk"><input id="keeprate" type="checkbox"> 保留源采样率（48 kHz 源将得到 3 072 000 Hz，多数播放器不认）</label>
  </div>

  <div class="row">
    <button id="go" disabled>开始转换</button>
    <button class="ghost" id="cancel" disabled>停止</button>
    <span class="sub" id="queue">&nbsp;</span>
  </div>

  <div id="dirsec" class="hide">
    <div class="sub" style="margin-bottom:8px">本地目录（<code>--dir</code>）</div>
    <table><thead><tr><th>文件</th><th>大小</th><th style="width:90px"></th></tr></thead><tbody id="dirlist"></tbody></table>
  </div>
</div>

<div class="card hide" id="res">
  <table><thead><tr><th>文件</th><th>状态</th><th style="width:170px">进度</th><th>输出</th><th style="width:110px"></th></tr></thead>
  <tbody id="rows"></tbody></table>
</div>

<div class="card">
  <details>
    <summary>提取自 JM21 的 All To DSD 参数（逆向结果）</summary>
    <table class="kv"><tbody>
      <tr><td>组件</td><td>/vendor/lib64/libfiioaudio.so &middot; get_pcm2dsd_data @ 0x19d90</td></tr>
      <tr><td>总开关</td><td>persist.sys.all.to.dsd</td></tr>
      <tr><td>DSD 档位</td><td>persist.sys.pcm2dsd.level &nbsp;0=DSD64 1=DSD128 2=DSD256 3=DSD512</td></tr>
      <tr><td>真实输入</td><td>int32 立体声 8 B/帧（w3=32 分支）；标度 1/2<sup>31</sup></td></tr>
      <tr><td>mode 分派</td><td>level&lt;2 &rarr; mode 0（8 抽头）；level&ge;2 &rarr; mode 2（4 抽头）；d8=16 恒定</td></tr>
      <tr><td>死配置</td><td>persist.sys.dsd.shaper.coeffs / dsd.delta.gain：读取函数零调用者</td></tr>
      <tr><td>设备工作点</td><td>0 dBFS &rarr; drive 0.5（与 NTF 小信号边界自洽，实测）</td></tr>
      <tr><td>验证</td><td>三方 byte-exact：固件 Unicorn == 本工具 == Python 参考（18 cases &times; 3 层）</td></tr>
      <tr><td>整形器(旧)</td><td><s>persist.sys.dsd.shaper.coeffs 默认 2，4 抽头</s> &mdash; 死配置接口，见上</td></tr>
      <tr><td>量化器结构</td><td>total = g&middot;u + &Sigma;f[k]&middot;e[n-1-k]; bit = (total&gt;=0); e = total-(2bit-1)</td></tr>
      <tr><td>反馈系数</td><td>H+A 恰好 = 1-(1-z<sup>-1</sup>)<sup>N</sup>，&Sigma;(H+A) = 1（DC 无泄漏）</td></tr>
      <tr><td>设备 Δ 增益</td><td>.rodata 0x7ee8 = -0.10166630249789134（-19.856 dB）</td></tr>
    </tbody></table>
  </details>
</div>

<div class="foot">本机运行 &middot; 输出为标准 DSF（4096 字节分块、LSB-first、按帧交织）<br>
内置 FLAC 解码器已与 libFLAC 逐样本比对一致</div>
</div>

<script>
const $=s=>document.querySelector(s), $$=s=>[...document.querySelectorAll(s)];
const jobs=[]; let busy=false;

function updTag(){ $('#tagmode').textContent='DSD'+$('#rate').value; updateProto(); updateChain(); }
function updateProto(){ const L=+$('#rate').value, t=+$('#taps').value||16; $('#proto').textContent=(L*t)+' 抽头原型'; }

/* Show the actual signal chain.  "DSD64" does NOT mean 44.1 kHz -- it means
   2.8224 MHz of 1-bit audio, and 44.1 kHz is only one of two ways to factor
   that number.  The JM21 presets factor it as 88.2 kHz x 32 (the device core
   always interpolates 32:1), so a DSD64 job there legitimately produces an
   88.2 kHz file, which looks wrong until you see where the number comes from.
   Both branches are fully determined by the rate selector, so show them. */
function updateChain(){
  const L=+$('#rate').value;
  const dsd=2822400*Math.pow(2, Math.round(Math.log2(L/64)));
  const khz=v=>{ v/1000; return (v/1000).toFixed(v%1000?1:0)+' kHz'; };
  if($('#jm21').checked){
    $('#chainNote').textContent =
      '设备链：输入 PCM '+khz(dsd/32)+' → 插值 ×32 → 1-bit '+khz(dsd)+
      '　（所以 DSD64 的中间 WAV 是 '+khz(dsd/32)+'，不是 44.1 kHz；这样能完整保留 48 kHz 源的 24 kHz 带宽）';
  }else{
    // the FIR base is picked by planRate(): the largest of 44100 x 2^n that is
    // still <= the source rate, subject to the interpolation factor staying
    // >= 64.  It therefore depends on the input, so state the rule rather than
    // pretend to know a number we do not have yet.
    $('#chainNote').textContent =
      'FIR 链：输入 PCM = 不超过源采样率的最大 44.1/88.2/176.4 kHz 基准（插值倍数须 ≥64）'+
      ' → 插值 ×'+L+' → 1-bit '+khz(dsd)+
      (L<256 ? '　（低于 DSD256 时不做 1-bit，直接输出该基准速率的 24-bit WAV）' : '')+
      '　44.1 与 48 kHz 源通常落在 44.1 kHz 基准';
  }
}
$('#rate').addEventListener('change',updTag);
$('#jm21').addEventListener('change',updateChain);
$('#taps').addEventListener('input',updateProto); updTag();

/* ---- parameter presets ---------------------------------------------------
   Built from measured behaviour (REVERSE_ENGINEERING.md sec.107.3, sec.110):
   the default FIR path NEEDS -3 dB + 0.05 dither; the --jm21 path needs
   0 dB / no dither to stay byte-exact with the firmware.  Mixing them up is
   what made the FIR output hiss and sound hoarse.                        */
const PRESETS = {
  listen: { rate:'64', shaper:'4', leak:'0.60', taps:'16', gain:'-3',  dither:'0.05',
            jm21:false, jm21mode:'0',
            note:'推荐听感（FIR 路径）：默认 -3 dB + 0.05 抖动。滤波过冲约 1.9 dB，0 dB 会让瞬态压过 1-bit 级；抖动抑制量化极限环。' },
  jm21l0: { rate:'64', shaper:'4', leak:'0.60', taps:'16', gain:'0',   dither:'0',
            jm21:true,  jm21mode:'0',
            note:'JM21 真实路径 level 0（设备默认档）：DSD64 = 2.8224 MHz 的 1-bit 流，8 抽头，0 dB 无抖动，与固件逐字节一致。注意设备核恒定 ×32，所以中间 PCM 是 88.2 kHz 而不是 44.1 kHz —— 这不是错，能完整保住 48 kHz 源的 24 kHz 带宽。' },
  jm21l2: { rate:'256', shaper:'4', leak:'0.60', taps:'16', gain:'0',   dither:'0',
            jm21:true,  jm21mode:'2',
            note:'JM21 真实路径 level 2（高档位）：DSD256 = 11.2896 MHz 的 1-bit 流（中间 PCM 352.8 kHz），4 抽头，0 dB 无抖动。' },
  clean:  { rate:'256', shaper:'4', leak:'0.60', taps:'64', gain:'-3',  dither:'0.05',
            jm21:false, jm21mode:'0',
            note:'最低失真（较慢）：DSD256 + 64 每相抽头，整形噪声推得更高、带内更好，文件约 4 倍。' },
};
function applyPreset(name){
  const p = PRESETS[name]; if(!p) return;
  $('#rate').value = p.rate; $('#shaper').value = p.shaper;
  $('#leak').value = p.leak;   $('#taps').value = p.taps;
  $('#gain').value = p.gain;   $('#dither').value = p.dither;
  $('#jm21').checked = p.jm21; $('#jm21mode').value = p.jm21mode;
  $('#presetNote').textContent = p.note;
  updTag(); render();
}
$$('[data-preset]').forEach(b=>b.addEventListener('click',()=>applyPreset(b.dataset.preset)));

function opts(){
  const g=parseFloat($('#gain').value)||0;
  return { r:$('#rate').value, s:$('#shaper').value, l:$('#leak').value, t:$('#taps').value,
           g:(-Math.pow(10,g/20)).toString(), d:$('#dither').value,
           jm:$('#jm21').checked ? 1 : 0, mo:$('#jm21mode').value,
           k:$('#keeprate').checked ? 1 : 0,
           ds:$('#compat').checked ? 0 : 1, lay:$('#planar').checked ? 1 : 0 };
}
function qs(o){ return Object.entries(o).map(([k,v])=>k+'='+encodeURIComponent(v)).join('&'); }

/* ---- drag & drop ---- */
const drop=$('#drop');
drop.addEventListener('click',()=>$('#file').click());
['dragenter','dragover'].forEach(e=>drop.addEventListener(e,ev=>{ev.preventDefault();drop.classList.add('over');}));
['dragleave','drop'].forEach(e=>drop.addEventListener(e,ev=>{ev.preventDefault();drop.classList.remove('over');}));
drop.addEventListener('drop',ev=>{
  const all=[...ev.dataTransfer.files];
  const good=all.filter(isAudio), bad=all.filter(f=>!isAudio(f));
  /* NOTE: do NOT assign these to $('#file').files -- the IDL attribute only
     accepts a FileList, and assigning a plain Array throws, which used to
     kill the whole drop handler before any row was added.  The upload
     sends j.file directly, the input element is only used for the
     click-to-select dialog. */
  if(good.length) addLocal(good);
  if(bad.length){
    bad.forEach(f=>jobs.push({name:f.name,size:f.size,st:'err',pct:0,
                              msg:'不支持的格式（支持 FLAC/WAV/AIFF/W64/CAF/M4A/MP3/AAC/OGG/OPUS/WMA/APE/WV）'}));
    $('#res').classList.remove('hide'); render();
  }
  if(all.length) $('#go').disabled=false;
});
$('#file').addEventListener('change',e=>addLocal([...e.target.files]));
function isAudio(f){ return /\.(flac|wav|wave|aif|aiff|aifc|w64|rf64|caf|m4a|mp4|aac|mp3|ogg|opus|wma|ape|wv)$/i.test(f.name); }

function addLocal(files){
  if(!files.length) return;
  files.forEach(f=>jobs.push({name:f.name,size:f.size,file:f,st:'wait',pct:0}));
  $('#res').classList.remove('hide');
  $('#go').disabled=false;
  $('#queue').textContent = jobs.filter(j=>j.st==='wait').length+' 个待转换';
  render();
}

function rowFor(j){
  let tr=document.querySelector('tr[data-n="'+CSS.escape(j.name)+'"]');
  if(!tr){ tr=document.createElement('tr'); tr.dataset.n=j.name;
    tr.innerHTML='<td class="n"></td><td class="st"></td><td><div class="bar"><i></i></div></td><td class="n"></td><td></td>';
    $('#rows').appendChild(tr); }
  return tr;
}
function render(){
  jobs.forEach(j=>{
    const tr=rowFor(j); if(!tr) return;
    tr.children[0].textContent=j.name;
    const s=tr.children[1]; s.textContent=j.msg||({wait:'等待',run:'转换中',ok:'完成',err:'失败'})[j.st]; s.className='st '+j.st;
    tr.children[2].firstChild.firstChild.style.width=(j.pct*100).toFixed(1)+'%';
    // size alone hides the thing that matters here: which PCM rate the chain
    // actually ran at.  A DSD64 JM21 job is an 88.2 kHz signal, not a 44.1 kHz
    // one, and the row used to say nothing about it.
    tr.children[3].innerHTML='';
    if(j.st==='ok'){
      const r=[]; if(j.inRate) r.push('源 '+j.inRate+' Hz');
      if(j.pcmRate) r.push('链上 PCM '+j.pcmRate+' Hz');
      if(j.dsdRate) r.push('1-bit '+j.dsdRate+' Hz'); else if(j.pcmRate) r.push('24-bit WAV');
      if(r.length) tr.children[3].appendChild(Object.assign(document.createElement('div'),{textContent:r.join(' → ')}));
      if(j.out) tr.children[3].appendChild(Object.assign(document.createElement('div'),{textContent:j.out,style:'opacity:.7'}));
    } else {
      tr.children[3].textContent=j.out||(j.note||'');
    }
    const a=tr.children[4]; a.innerHTML='';
    if(j.st==='ok'&&j.id)  { const b=document.createElement('a'); b.href='/download?id='+j.id;
      // the file is a .wav, not a .dsf, whenever the rate is below DSD256
      b.textContent='下载 '+((j.name&&j.name.split('.').pop())||'DSF').toUpperCase(); a.appendChild(b); }
  });
  $('#queue').textContent = jobs.filter(j=>j.st==='wait').length+' 个待转换';
}

async function upload(j){
  const q=qs(Object.assign({name:j.name},opts()));
  j.xhr=new XMLHttpRequest();
  return new Promise((res,rej)=>{
    j.xhr.open('POST','/api/convert?'+q);
    j.xhr.setRequestHeader('Content-Type','application/octet-stream');
    j.xhr.upload.onprogress=e=>{ if(e.lengthComputable){ j.pct=0.35*e.loaded/e.total; render(); } };
    j.xhr.onload=()=>{ try{ const d=JSON.parse(j.xhr.responseText);
        if(d.ok){ j.id=d.id; j.pct=1; j.out=fmt(d.bytes); res(d); }
        else { j.st='err'; j.msg=d.err||'失败'; render(); rej(new Error(j.msg)); }
      }catch(e){ j.st='err'; j.msg='服务器错误'; render(); rej(e); } };
    j.xhr.onerror=()=>{ j.st='err'; j.msg='网络错误'; render(); rej(new Error('net')); };
    j.xhr.send(j.file);
  });
}
function fmt(b){ return b>=1073741824? (b/1073741824).toFixed(2)+' GiB' : (b/1048576).toFixed(1)+' MiB'; }

/* One poll, with a few retries.  A conversion runs for minutes and the loop
   hits the server 5x a second the whole time, so a single dropped connection
   should not end the job with a raw "Failed to fetch" -- that message gave no
   clue whether the conversion died or the server did. */
async function jobOnce(id){
  for(let a=0;a<5;a++){
    try{ const r=await fetch('/api/job?id='+id); if(r.ok) return await r.json(); }
    catch(e){ /* server not answering right now */ }
    await new Promise(r=>setTimeout(r,200*(a+1)));
  }
  throw new Error('无法连接本地服务器（可能已关闭），请重新启动 flac2dsf --web 后再试');
}

async function poll(j){
  for(;;){
    if(j.st!=='run') return;
    const d=await jobOnce(j.id);
    if(d.done||d.err){ j.st=d.err?'err':'ok'; j.pct=1; j.msg=d.err||''; j.out=fmt(d.bytes||0); j.dsdRate=d.dsdRate; j.frames=d.frames; j.channels=d.channels; j.note=d.note; j.inRate=d.inRate; j.pcmRate=d.pcmRate; j.name=d.name; render(); return; }
    j.pct=0.35+0.65*d.progress; j.msg=d.stage||'转换中'; render();
    await new Promise(r=>setTimeout(r,220));
  }
}

$('#go').addEventListener('click',async()=>{
  if(busy) return; busy=true; $('#go').disabled=true; $('#cancel').disabled=false;
  for(const j of jobs){
    if(j.st==='ok'||j.st==='err') continue;
    j.st='run'; j.msg='上传中'; j.pct=0; render();
    try{
      if(j.file){ const d=await upload(j); j.st='run'; await poll(j);
                  j.dsdRate=d.dsdRate; j.frames=d.frames; j.channels=d.channels; }
      else { const d=await (await fetch('/api/convert-local?name='+encodeURIComponent(j.name)+'&'+qs(opts()),{method:'POST'})).json();
             if(!d.ok){ throw new Error(d.err); }
             j.id=d.id; j.st='run'; j.pct=0.35; await poll(j);
             j.dsdRate=d.dsdRate; j.frames=d.frames; j.channels=d.channels; }
    }catch(e){ if(j.st!=='err'){ j.st='err'; j.msg=e.message; } render(); }
  }
  busy=false; $('#cancel').disabled=true; $('#go').disabled=false;
  render();
});

$('#cancel').addEventListener('click',()=>{
  jobs.filter(j=>j.st==='run'&&j.id).forEach(j=>fetch('/api/cancel?id='+j.id,{method:'POST'}));
  jobs.filter(j=>j.xhr).forEach(j=>{ j.xhr.abort(); j.st='err'; j.msg='已取消'; });
  render();
});

/* ---- local folder listing ---- */
(async()=>{
  try{
    const d=await (await fetch('/api/list')).json();
    if(!d.files) return;
    $('#dirsec').classList.remove('hide');
    $('#dirlist').innerHTML='';
    d.files.forEach(f=>{
      const tr=document.createElement('tr');
      tr.innerHTML='<td class="n"></td><td class="n"></td><td></td>';
      tr.children[0].textContent=f.name; tr.children[1].textContent=fmt(f.size);
      const b=document.createElement('button'); b.className='ghost'; b.textContent='转换';
      b.onclick=()=>{ if(busy) return;
        jobs.push({name:f.name,size:f.size,st:'wait',pct:0,local:true});
        $('#res').classList.remove('hide'); $('#go').disabled=false; render(); $('#go').click(); };
      tr.children[2].appendChild(b); $('#dirlist').appendChild(tr);
    });
  }catch(e){}
})();
</script>
</body></html>)HTML";

// ---------------------------------------------------------------- http utils
struct Job {
    std::string path;             // output .dsf on disk
    std::string downloadName;
    std::string dir;              // %TEMP% scratch dir the janitor must not touch
    std::atomic<bool> cancel{false};
    std::mutex m;
    double progress = 0.0;
    std::string stage = "queued";
    bool done = false;
    std::string err;
    uint64_t bytes = 0, frames = 0, dsdSamples = 0;
    uint32_t dsdRate = 0;
    uint32_t inRate = 0;
    uint32_t pcmRate = 0;   // rate actually fed to the interpolator
    std::string note;
    int channels = 0;
};

std::mutex g_jobsM;
std::map<std::string, std::shared_ptr<Job>> g_jobs;
std::string g_dir;

std::string urlDecode(const std::string& s) {
    std::string o;
    for (size_t i = 0; i < s.size(); ++i) {
        if (s[i] == '+') o += ' ';
        else if (s[i] == '%' && i + 2 < s.size()) {
            auto hx = [](char c) { return c <= '9' ? c - '0' : (c | 32) - 'a' + 10; };
            o += (char)(hx(s[i + 1]) * 16 + hx(s[i + 2]));
            i += 2;
        } else o += s[i];
    }
    return o;
}

std::map<std::string, std::string> parseQuery(const std::string& q) {
    std::map<std::string, std::string> m;
    size_t i = 0;
    while (i < q.size()) {
        size_t j = q.find('&', i);
        if (j == std::string::npos) j = q.size();
        std::string kv = q.substr(i, j - i), k, v;
        size_t e = kv.find('=');
        if (e == std::string::npos) k = kv; else { k = kv.substr(0, e); v = kv.substr(e + 1); }
        m[urlDecode(k)] = urlDecode(v);
        i = j + 1;
    }
    return m;
}

std::string jsonEscape(const std::string& s) {
    std::string o;
    for (char c : s) {
        if (c == '"' || c == '\\') { o += '\\'; o += c; }
        else if (c == '\n') o += "\\n";
        else if ((unsigned char)c < 0x20) { char b[8]; std::snprintf(b, sizeof b, "\\u%04x", c); o += b; }
        else o += c;
    }
    return o;
}

std::string jsonNum(double v) {
    char b[32];
    std::snprintf(b, sizeof b, "%.6f", v);
    return b;
}

bool sendAll(SOCKET s, const char* p, size_t n) {
    size_t off = 0;
    while (off < n) {
        int k = ::send(s, p + off, (int)(n - off), 0);
        if (k <= 0) return false;
        off += (size_t)k;
    }
    return true;
}
void sendText(SOCKET s, int code, const char* type, const std::string& body) {
    char hdr[512];
    std::snprintf(hdr, sizeof hdr,
        "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %llu\r\n"
        "Cache-Control: no-store\r\nConnection: close\r\n\r\n",
        code, code == 200 ? "OK" : "Error", type, (unsigned long long)body.size());
    sendAll(s, hdr, std::strlen(hdr));
    if (!body.empty()) sendAll(s, body.data(), body.size());
}

// path-safe file name.  Bytes >= 0x80 are kept so UTF-8 names survive: testing
// them with isalnum() turns every Chinese character into an underscore, which is
// what produced names like "_________ - ____________.dsf".
std::string safeName(const std::string& n) {
    std::string o;
    for (unsigned char c : n) {
        const bool bad = (c < 0x20) || c == 0x7f || c == '/' || c == '\\' || c == ':' ||
                         c == '*' || c == '?' || c == '"' || c == '<' || c == '>' || c == '|';
        o += bad ? '_' : (char)c;
    }
    // no traversal, and keep the tail (which holds the extension)
    while (o.size() > 120) o.erase(o.begin());
    if (o.empty() || o == "." || o == "..") o = "input.flac";
    return o;
}

std::string tmpDir() {
    char buf[MAX_PATH];
    if (GetTempPathA(MAX_PATH, buf)) return std::string(buf);
    return ".\\";
}

// What the pipeline can actually decode.  Two independent filters apply to
// every input -- the browser's isAudio() and this one -- and they drifted
// apart twice (sec.118), so keep the extension set identical on both sides:
// add here and in kUI's isAudio() regex in the same edit.
static bool isAudioExt(const std::string& lowerExt) {
    static const char* kExt[] = {
        ".flac", ".wav", ".wave", ".aif", ".aiff", ".aifc", ".w64", ".rf64", ".caf",
        ".m4a", ".mp4", ".aac", ".mp3", ".ogg", ".opus", ".wma", ".ape", ".wv"
    };
    for (const char* e : kExt) if (lowerExt == e) return true;
    return false;
}

// ---------------------------------------------------------------- janitor
// Every uploaded track lands in %TEMP%\flac2dsf-<pid>-<seq>\ and is kept
// there afterwards so the result can still be downloaded.  A DSD256 render of
// one song is ~1 GiB next to the input, and nothing ever removed the directory,
// so an afternoon of testing filled TEMP with 24 GiB across 145 leftovers.
// Sweep anything that is neither in flight nor touched recently; the 60 min
// floor is what makes a click on "下载 DSF" safe.
std::mutex g_tmpM;
std::set<std::string> g_tmpLive;            // dirs a live job is still writing

static void removeTree(const std::string& dir) {
    WIN32_FIND_DATAA fd;
    HANDLE h = FindFirstFileA((dir + "\\*").c_str(), &fd);
    if (h != INVALID_HANDLE_VALUE) {
        do {
            if (!std::strcmp(fd.cFileName, ".") || !std::strcmp(fd.cFileName, "..")) continue;
            const std::string p = dir + "\\" + fd.cFileName;
            if (fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) removeTree(p);
            else {
                SetFileAttributesA(p.c_str(), FILE_ATTRIBUTE_NORMAL);
                DeleteFileA(p.c_str());
            }
        } while (FindNextFileA(h, &fd));
        FindClose(h);
    }
    RemoveDirectoryA(dir.c_str());
}

static unsigned long long minutesNow() {
    FILETIME ft;
    GetSystemTimeAsFileTime(&ft);
    ULARGE_INTEGER u;
    u.LowPart = ft.dwLowDateTime;
    u.HighPart = ft.dwHighDateTime;
    return u.QuadPart / 600000000ULL;         // 100 ns ticks -> minutes
}

static void sweepTemp(unsigned long long staleMinutes) {
    const std::string base = tmpDir();
    WIN32_FIND_DATAA fd;
    HANDLE h = FindFirstFileA((base + "flac2dsf-*").c_str(), &fd);
    if (h == INVALID_HANDLE_VALUE) return;
    std::vector<std::string> doomed;
    do {
        if (!(fd.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) continue;
        const std::string dir = base + fd.cFileName;
        {
            std::lock_guard<std::mutex> lk(g_tmpM);
            if (g_tmpLive.count(dir)) continue;
        }
        WIN32_FILE_ATTRIBUTE_DATA fa;
        if (!GetFileAttributesExA(dir.c_str(), GetFileExInfoStandard, &fa)) continue;
        ULARGE_INTEGER u;
        u.LowPart = fa.ftLastWriteTime.dwLowDateTime;
        u.HighPart = fa.ftLastWriteTime.dwHighDateTime;
        if (minutesNow() - u.QuadPart / 600000000ULL > staleMinutes) doomed.push_back(dir);
    } while (FindNextFileA(h, &fd));
    FindClose(h);
    for (const std::string& d : doomed) {
        removeTree(d);
        std::printf("   swept %s\n", d.c_str());
    }
    if (!doomed.empty()) std::fflush(stdout);
}

static void janitorThread() {
    for (;;) {
        ::Sleep(5 * 60 * 1000);
        // An exception escaping a detached thread calls std::terminate and
        // takes the whole server with it, silently.  Sweeping is housekeeping;
        // it is never worth that.
        try { sweepTemp(60); }
        catch (const std::exception& e) { std::printf("   sweep failed: %s\n", e.what()); std::fflush(stdout); }
        catch (...) { std::printf("   sweep failed: unknown error\n"); std::fflush(stdout); }
    }
}

Options optsFromQuery(const std::map<std::string, std::string>& q) {
    Options o;
    auto num = [&](const char* k, double def) {
        auto it = q.find(k);
        return it == q.end() || it->second.empty() ? def : std::atof(it->second.c_str());
    };
    o.L = (int)num("r", 256);
    o.shaperOrder = (int)num("s", 4);
    o.taps = (int)num("t", 16);
    o.leak = num("l", 0.60);
    o.gainLin = num("g", -0.707946);
    o.ditherLsb = num("d", 0.05);
    o.beta = num("b", 9.0);
    o.cutoff = num("co", 0.90);
    o.standardRate = num("k", 0.0) == 0.0;
    o.dataSizeHeader = num("ds", 1.0) != 0.0;
    o.planarBlocks = num("lay", 0.0) != 0.0;
    o.jm21 = num("jm", 0.0) != 0.0;
    o.jm21Mode = (int)num("mo", 0.0);
    o.arg6 = (int)num("ar", 0.0);
    if (o.jm21Mode < 0 || o.jm21Mode > 2) o.jm21Mode = 0;
    if (o.arg6 < 0 || o.arg6 > 16) o.arg6 = 0;
    // Do NOT force planarBlocks for --jm21 here: the packed stream is already
    // [A][B] byte-interleaved in firmware wire order, so forcing planar made
    // the JM21 presets play at the wrong pitch and speed with noise
    // (measured 966 Hz instead of 1000 Hz on a 1 kHz tone, RE doc sec.114).
    // The CLI stopped doing this in sec.115; this path had been left behind.
    if (o.L != 64 && o.L != 128 && o.L != 256 && o.L != 512) o.L = 256;
    if (o.shaperOrder < 1 || o.shaperOrder > 8) o.shaperOrder = 4;
    o.taps = std::max(4, std::min(256, o.taps));
    if (!(o.leak > 0.0 && o.leak <= 1.0)) o.leak = 0.60;
    return o;
}

std::string jobJson(const Job& j) {
    std::string s = "{";
    s += "\"progress\":" + jsonNum(j.progress);
    s += ",\"stage\":\"" + jsonEscape(j.stage) + "\"";
    s += ",\"done\":" + std::string(j.done ? "true" : "false");
    s += ",\"err\":\"" + jsonEscape(j.err) + "\"";
    s += ",\"bytes\":" + std::to_string(j.bytes);
    s += ",\"frames\":" + std::to_string(j.frames);
    s += ",\"dsdSamples\":" + std::to_string(j.dsdSamples);
    s += ",\"dsdRate\":" + std::to_string(j.dsdRate);
    s += ",\"channels\":" + std::to_string(j.channels);
    s += ",\"inRate\":" + std::to_string(j.inRate);
    s += ",\"pcmRate\":" + std::to_string(j.pcmRate);
    s += ",\"name\":\"" + jsonEscape(j.downloadName) + "\"";
    s += ",\"note\":\"" + jsonEscape(j.note) + "\"";
    s += "}";
    return s;
}

// Two small probes used by the job wrapper below.  Peak working set is
// logged around every job: if the server is ever killed for memory, this is
// where it will show.
void logLine(const std::string& s) {
    std::printf("%s\n", s.c_str());
    std::fflush(stdout);
}

double peakWorkingSetMiB() {
    PROCESS_MEMORY_COUNTERS pmc;
    std::memset(&pmc, 0, sizeof pmc);
    pmc.cb = sizeof pmc;
    if (!GetProcessMemoryInfo(GetCurrentProcess(), &pmc, sizeof pmc)) return -1.0;
    return (double)pmc.PeakWorkingSetSize / (1024.0 * 1024.0);
}

// What the server was doing when it died.  Written by the job thread, read by
// the crash handler -- deliberately lock-free, because taking a mutex inside an
// unhandled-exception filter on a possibly-corrupt heap is how you lose the
// report you were trying to write.
char g_currentJob[256] = "idle";

static void noteJob(const char* s) {
    std::snprintf(g_currentJob, sizeof g_currentJob, "%s", s);
}

void startJob(std::shared_ptr<Job> job, Options o) {
    std::thread([job, o]() mutable {
        {
            std::lock_guard<std::mutex> lk(g_tmpM);
            g_tmpLive.insert(job->dir);
        }
        noteJob(o.in.c_str());
        logLine("   job start: " + o.in.substr(o.in.find_last_of('\\') + 1) +
                " -> " + std::to_string(o.L) + "x, peak WS before " +
                std::to_string((long)peakWorkingSetMiB()) + " MiB");
        Result r;
        try {
            bool ok = convertFile(o, r, [&](double v, const char* stage) {
                std::lock_guard<std::mutex> lk(job->m);
                job->progress = v;
                job->stage = stage;
                return !job->cancel.load();
            });
            std::lock_guard<std::mutex> lk(job->m);
            job->done = true;
            job->progress = 1.0;
            job->stage = ok ? "done" : "cancelled";
            job->err = ok ? "" : (r.err.empty() ? "cancelled" : r.err);
            job->bytes = r.bytes;
            job->frames = r.frames;
            job->dsdSamples = r.dsdSamples;
            job->dsdRate = r.dsdRate;
            job->inRate = r.inRate;
            job->pcmRate = r.pcmRate;
            job->note = r.note;
            job->channels = r.channels;
            // The -r<256 WAV path writes "<name>.dsf.wav", so the job must
            // follow Result::outPath.  Pointing the download at o.out instead
            // is what produced "file gone" for every low-rate conversion.
            if (!r.outPath.empty()) {
                job->path = r.outPath;
                const size_t bs = r.outPath.find_last_of('\\');
                const std::string base = bs == std::string::npos
                                       ? r.outPath : r.outPath.substr(bs + 1);
                if (!base.empty()) job->downloadName = base;
            }
        } catch (const std::exception& e) {
            std::lock_guard<std::mutex> lk(job->m);
            job->done = true;
            job->progress = 1.0;
            job->stage = "failed";
            job->err = std::string("internal error: ") + e.what();
            std::printf("   job failed: %s\n", e.what()); std::fflush(stdout);
        } catch (...) {
            // same reason as the janitor: escaping a detached thread is fatal
            std::lock_guard<std::mutex> lk(job->m);
            job->done = true;
            job->progress = 1.0;
            job->stage = "failed";
            job->err = "internal error (unknown exception)";
            std::printf("   job failed: unknown exception\n"); std::fflush(stdout);
        }
        // the scratch dir stays on disk for the download; the janitor removes
        // it once it has been quiet for an hour
        {
            std::lock_guard<std::mutex> lk(g_tmpM);
            g_tmpLive.erase(job->dir);
        }
        logLine("   job end:   peak WS after " + std::to_string((long)peakWorkingSetMiB()) + " MiB");
        noteJob("idle");
    }).detach();
}

void handle(SOCKET s) {
    std::string req;
    char buf[16384];
    size_t hdrEnd = std::string::npos;
    // read headers
    for (;;) {
        int k = ::recv(s, buf, sizeof buf, 0);
        if (k <= 0) { ::closesocket(s); return; }
        req.append(buf, (size_t)k);
        hdrEnd = req.find("\r\n\r\n");
        if (hdrEnd != std::string::npos) break;
        if (req.size() > (1u << 20)) { sendText(s, 431, "text/plain", "headers too large"); ::closesocket(s); return; }
    }
    std::string head = req.substr(0, hdrEnd);

    size_t sp1 = head.find(' '), sp2 = head.find(' ', sp1 + 1);
    if (sp1 == std::string::npos || sp2 == std::string::npos) { sendText(s, 400, "text/plain", "bad request"); ::closesocket(s); return; }
    std::string method = head.substr(0, sp1);
    std::string target = head.substr(sp1 + 1, sp2 - sp1 - 1);

    size_t qm = target.find('?');
    std::string path = qm == std::string::npos ? target : target.substr(0, qm);
    auto q = parseQuery(qm == std::string::npos ? "" : target.substr(qm + 1));

    // Note: do NOT shutdown(SD_BOTH) before closing.  It resets any connection that
// still has unread data, and on Windows that makes the *listening* accept()
// fail with WSAECONNRESET, which used to take the whole server down.
auto finish = [&]() { ::closesocket(s); };

    std::printf("   %-6s %s\n", method.c_str(), path.c_str());
    std::fflush(stdout);

    size_t cl = 0;
    bool chunked = false;
    { std::string lower; lower.reserve(head.size()); for (char c : head) lower += (char)tolower((unsigned char)c);
      size_t p = lower.find("content-length:");
      if (p != std::string::npos) cl = (size_t)std::strtoull(head.c_str() + p + 15, nullptr, 10);
      chunked = lower.find("transfer-encoding:") != std::string::npos &&
                lower.find("chunked", lower.find("transfer-encoding:")) != std::string::npos; }

    // ---- read the request body -------------------------------------------
    // Browsers send a Content-Length for a File body, but other clients (and
    // any proxy in between) may switch to "Transfer-Encoding: chunked", so
    // both framings have to be handled.
    std::string bodyBuf = req.substr(hdrEnd + 4);
    std::string body;
    auto recvMore = [&]() -> bool {
        int k = ::recv(s, buf, sizeof buf, 0);
        if (k <= 0) return false;
        bodyBuf.append(buf, (size_t)k);
        return true;
    };

    if (chunked) {
        size_t pos = 0;                 // cursor into bodyBuf (never truncated)
        bool ok = true;
        for (;;) {
            size_t eol = bodyBuf.find("\r\n", pos);
            while (eol == std::string::npos) { if (!recvMore()) { ok = false; break; } eol = bodyBuf.find("\r\n", pos); }
            if (!ok) break;
            size_t sz = (size_t)std::strtoull(bodyBuf.c_str() + pos, nullptr, 16);
            if (sz > (size_t)2 * 1024 * 1024 * 1024) { ok = false; break; }   // bogus chunk
            pos = eol + 2;
            if (sz == 0) break;                         // last chunk
            while (bodyBuf.size() < pos + sz + 2) { if (!recvMore()) { ok = false; break; } }
            if (!ok) break;
            body.insert(body.end(), bodyBuf.begin() + (long)pos, bodyBuf.begin() + (long)(pos + sz));
            pos += sz + 2;                              // skip the chunk's trailing CRLF
        }
        if (!ok) { sendText(s, 400, "application/json", "{\"err\":\"bad or truncated chunked body\"}"); finish(); return; }
    } else if (cl > 0) {
        while (bodyBuf.size() < cl && recvMore()) {}
        if (bodyBuf.size() > cl) bodyBuf.resize(cl);
        if (bodyBuf.size() < cl) { sendText(s, 400, "application/json", "{\"err\":\"truncated upload\"}"); finish(); return; }
        body = bodyBuf;
    }

    // ------------------------------------------------------------------ GET /
    if (method == "GET" && (path == "/" || path == "/index.html")) {
        sendText(s, 200, "text/html; charset=utf-8", kUI);
        finish(); return;
    }

    // -------------------------------------------------------------- GET /api/list
    if (method == "GET" && path == "/api/list") {
        std::string j = "{\"dir\":\"\",\"files\":[";
        if (!g_dir.empty()) {
            j = "{\"dir\":\"" + jsonEscape(g_dir) + "\",\"files\":[";
            WIN32_FIND_DATAA fd;
            std::string pat = g_dir + "\\*";
            HANDLE h = FindFirstFileA(pat.c_str(), &fd);
            bool first = true;
            if (h != INVALID_HANDLE_VALUE) {
                do {
                    std::string n = fd.cFileName;
                    // find_last_of returns npos when there is no dot, and
                    // substr(npos) throws -- the "n.size() > 4" guard that used
                    // to stand here did not actually rule that out (a 5-char
                    // name like "ASU01" passed it).  Also: this filter listed
                    // only 3 extensions while the pipeline accepts 18, so the
                    // local-folder list silently hid every m4a/mp3.
                    const size_t dot = n.find_last_of('.');
                    std::string e = dot == std::string::npos ? "" : n.substr(dot);
                    for (auto& c : e) c = (char)tolower((unsigned char)c);
                    if (!isAudioExt(e)) continue;
                    if (!n.empty() && n[0] == '.') continue;
                    // GetFileExInfoStandard fills a whole WIN32_FILE_ATTRIBUTE_DATA
                    // (not just an 8 byte LARGE_INTEGER) - undersizing it smashed
                    // the stack and the heap manager aborted the process later on.
                    WIN32_FILE_ATTRIBUTE_DATA fa;
                    uint64_t sz = 0;
                    std::string full = g_dir + "\\" + n;
                    if (GetFileAttributesExW(f2d_widen(full).c_str(), GetFileExInfoStandard, &fa))
                        sz = ((uint64_t)fa.nFileSizeHigh << 32) | fa.nFileSizeLow;
                    if (!first) j += ",";
                    first = false;
                    j += "{\"name\":\"" + jsonEscape(n) + "\",\"size\":" + std::to_string(sz) + "}";
                } while (FindNextFileA(h, &fd));
                FindClose(h);
            }
            j += "]}";
        } else j = "{\"files\":[]}";
        sendText(s, 200, "application/json", j);
        finish(); return;
    }

    // -------------------------------------------------------------- GET /api/job
    if (method == "GET" && path == "/api/job") {
        auto it = q.find("id");
        std::lock_guard<std::mutex> lk(g_jobsM);
        if (it == q.end()) { sendText(s, 400, "application/json", "{\"err\":\"no id\"}"); finish(); return; }
        auto jt = g_jobs.find(it->second);
        if (jt == g_jobs.end()) { sendText(s, 404, "application/json", "{\"err\":\"no such job\"}"); finish(); return; }
        std::lock_guard<std::mutex> lk2(jt->second->m);
        sendText(s, 200, "application/json", jobJson(*jt->second));
        finish(); return;
    }

    // ------------------------------------------------------------ POST /api/cancel
    if (method == "POST" && path == "/api/cancel") {
        auto it = q.find("id");
        std::lock_guard<std::mutex> lk(g_jobsM);
        if (it != q.end()) { auto jt = g_jobs.find(it->second); if (jt != g_jobs.end()) jt->second->cancel = true; }
        sendText(s, 200, "application/json", "{\"ok\":true}");
        finish(); return;
    }

    // --------------------------------------------------------- GET /download?id=
    if (method == "GET" && path == "/download") {
        auto it = q.find("id");
        std::shared_ptr<Job> job;
        if (it != q.end()) {
            std::lock_guard<std::mutex> lk(g_jobsM);
            auto jt = g_jobs.find(it->second);
            if (jt != g_jobs.end()) job = jt->second;
        }
        if (!job) { sendText(s, 404, "text/plain", "not found"); finish(); return; }
        FILE* f = f2d_fopen(job->path, "rb");
        if (!f) { sendText(s, 404, "text/plain", "file gone"); finish(); return; }
        std::fseek(f, 0, SEEK_END); long sz = std::ftell(f); std::fseek(f, 0, SEEK_SET);
        char hdr[1024];
        // filename* carries the real UTF-8 name (RFC 5987); the plain filename=
        // parameter stays ASCII for clients that ignore it
        std::snprintf(hdr, sizeof hdr,
            "HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\n"
            "Content-Disposition: attachment; filename=\"%s\"; filename*=UTF-8''%s\r\n"
            "Content-Length: %ld\r\n"
            "Connection: close\r\n\r\n",
            f2d_asciiFallback(job->downloadName).c_str(),
            f2d_pctEncode(job->downloadName).c_str(), sz);
        sendAll(s, hdr, std::strlen(hdr));
        std::vector<char> io(1 << 16);
        while (sz > 0) {
            size_t want = (size_t)std::min<long>(sz, (long)io.size());
            size_t got = std::fread(io.data(), 1, want, f);
            if (!got) break;
            if (!sendAll(s, io.data(), got)) break;
            sz -= (long)got;
        }
        std::fclose(f);
        finish(); return;
    }

    // ------------------------------------------------------- POST /api/convert
    if (method == "POST" && path == "/api/convert") {
        if (body.empty()) { sendText(s, 400, "application/json", "{\"err\":\"empty body\"}"); finish(); return; }
        if (body.size() > (size_t)2 * 1024 * 1024 * 1024) { sendText(s, 413, "application/json", "{\"err\":\"file too large\"}"); finish(); return; }
        std::string name = q.count("name") ? safeName(q["name"]) : "input.flac";
        size_t dot = name.find_last_of('.');
        std::string stem = dot == std::string::npos ? name : name.substr(0, dot);
        std::string ext = dot == std::string::npos ? ".flac" : name.substr(dot);
        if (ext == ".wav" || ext == ".wave") ext = ".wav";

        static std::atomic<uint64_t> seq{1};
        std::string id = std::to_string((uint64_t)GetCurrentProcessId()) + "-" + std::to_string(seq++);
        std::string dir = tmpDir() + "flac2dsf-" + id;
        f2d_mkdir(dir);

        std::string inPath = dir + "\\in" + ext;
        FILE* f = f2d_fopen(inPath, "wb");
        if (!f) { sendText(s, 500, "application/json", "{\"err\":\"cannot create temp file\"}"); finish(); return; }
        std::fwrite(body.data(), 1, body.size(), f);
        std::fclose(f);

        Options o = optsFromQuery(q);
        o.in = inPath;
        o.out = dir + "\\" + stem + ".dsf";

        auto job = std::make_shared<Job>();
        job->path = o.out;
        job->downloadName = stem + ".dsf";
        job->dir = dir;
        job->stage = "queued";
        {
            std::lock_guard<std::mutex> lk(g_jobsM);
            g_jobs[id] = job;
            if (g_jobs.size() > 64) g_jobs.erase(g_jobs.begin());
        }
        startJob(job, o);
        sendText(s, 200, "application/json",
                 "{\"ok\":true,\"id\":\"" + id + "\",\"rate\":" + std::to_string(o.L) + "}");
        finish(); return;
    }

    // ------------------------------------------------- POST /api/convert-local
    if (method == "POST" && path == "/api/convert-local") {
        if (g_dir.empty()) { sendText(s, 400, "application/json", "{\"err\":\"no --dir configured\"}"); finish(); return; }
        auto it = q.find("name");
        if (it == q.end()) { sendText(s, 400, "application/json", "{\"err\":\"no name\"}"); finish(); return; }
        std::string name = safeName(it->second);
        std::string full = g_dir + "\\" + name;
        if (name.find("..") != std::string::npos || !f2d_exists(full)) {
            sendText(s, 400, "application/json", "{\"err\":\"file not found\"}"); finish(); return;
        }
        size_t dot = name.find_last_of('.');
        std::string stem = dot == std::string::npos ? name : name.substr(0, dot);

        static std::atomic<uint64_t> seq2{1};
        std::string id = "L" + std::to_string(seq2++);
        Options o = optsFromQuery(q);
        o.in = full;
        o.out = g_dir + "\\" + stem + ".dsf";

        auto job = std::make_shared<Job>();
        job->path = o.out;
        job->downloadName = stem + ".dsf";
        job->dir = full.substr(0, full.find_last_of('\\'));   // --dir, not TEMP
        {
            std::lock_guard<std::mutex> lk(g_jobsM);
            g_jobs[id] = job;
            if (g_jobs.size() > 64) g_jobs.erase(g_jobs.begin());
        }
        startJob(job, o);
        sendText(s, 200, "application/json",
                 "{\"ok\":true,\"id\":\"" + id + "\",\"rate\":" + std::to_string(o.L) + "}");
        finish(); return;
    }

    sendText(s, 404, "text/plain", "not found");
    finish();
}

} // namespace

// The server has now died twice mid-conversion with no crash record, no
// "accept loop ended", and an exit code that matches neither a CRT abort nor
// an SEH exception -- so the process was being removed from outside while a
// job was running.  Guessing which of those it is does not converge; make the
// process say what happened to it instead.  Cheap, and it is the only thing
// that can settle it.
static void installCrashHandlers(const std::string& logPath) {
    static std::string g_log;
    g_log = logPath;
    std::set_terminate([]() {
        FILE* f = std::fopen(g_log.c_str(), "a");
        if (f) { std::fprintf(f, "[fatal] std::terminate reached\n"); std::fclose(f); }
        std::abort();
    });
    SetUnhandledExceptionFilter([](EXCEPTION_POINTERS* ep) -> LONG {
        FILE* f = std::fopen(g_log.c_str(), "a");
        auto say = [&](const char* s) {
            if (f) std::fputs(s, f);
            std::fputs(s, stderr);
        };
        const DWORD code = ep && ep->ExceptionRecord ? ep->ExceptionRecord->ExceptionCode : 0;
        void* addr = ep && ep->ExceptionRecord ? ep->ExceptionRecord->ExceptionAddress : nullptr;
        // for an access violation this is the address that was actually
        // touched -- usually the more informative half of the pair
        void* target = nullptr;
        if (ep && ep->ExceptionRecord && ep->ExceptionRecord->NumberParameters >= 2)
            target = (void*)ep->ExceptionRecord->ExceptionInformation[1];
        char buf[320];
        std::snprintf(buf, sizeof buf, "[fatal] exception 0x%08lX at %p, target %p\n",
                      (unsigned long)code, addr, target);
        say(buf);
        std::snprintf(buf, sizeof buf, "       job: %s\n", g_currentJob);
        say(buf);

        // Symbolise.  Our own exe is a static, unstripped build, so the
        // addresses inside it resolve to function names; anything else comes
        // back as module+offset, which is still enough to name the DLL.
        // MinGW declares SYMBOL_INFO::Name as char[1], so the name cannot be
        // pointed at a separate buffer; lay the three fields out flat instead,
        // which is exactly the struct's real layout.
        struct SymBuf {
            ULONG64 sizeOfStruct;
            ULONG64 maxNameLen;
            char    name[512];
        };
        auto resolve = [&](void* a, char* out, size_t outN) -> bool {
            SymBuf sb; memset(&sb, 0, sizeof sb);
            sb.sizeOfStruct = sizeof(SYMBOL_INFO);
            sb.maxNameLen = 511;
            DWORD64 disp = 0;
            PSYMBOL_INFO si = (PSYMBOL_INFO)&sb;
            if (!SymFromAddr(GetCurrentProcess(), (DWORD64)a, &disp, si)) return false;
            std::snprintf(out, outN, "%s + 0x%llx", sb.name, (unsigned long long)disp);
            return true;
        };

        SymInitialize(GetCurrentProcess(), nullptr, TRUE);
        char sym[560];
        if (resolve(addr, sym, sizeof sym)) {
            std::snprintf(buf, sizeof buf, "       at %s\n", sym);
        } else {
            std::snprintf(buf, sizeof buf, "       at %p (no symbol)\n", addr);
        }
        say(buf);
        void* frames[32];
        const WORD n = RtlCaptureStackBackTrace(0, 32, frames, nullptr);
        for (WORD i = 0; i < n && i < 24; ++i) {
            if (resolve(frames[i], sym, sizeof sym))
                std::snprintf(buf, sizeof buf, "       #%u %s\n", (unsigned)i, sym);
            else
                std::snprintf(buf, sizeof buf, "       #%u %p\n", (unsigned)i, frames[i]);
            say(buf);
        }
        SymCleanup(GetCurrentProcess());
        if (f) std::fclose(f);
        std::fflush(stderr);
        return EXCEPTION_EXECUTE_HANDLER;
    });
}

int runWeb(int port, const std::string& dir, bool openBrowser) {    {
        char t[MAX_PATH + 1] = {0};
        const DWORD n = GetTempPathA(MAX_PATH, t);
        installCrashHandlers(std::string(t, n) + "flac2dsf-server.log");
    }
    WSADATA wsa;
    if (WSAStartup(MAKEWORD(2, 2), &wsa) != 0) { std::fprintf(stderr, "WSAStartup failed\n"); return 1; }

    if (!dir.empty()) {
        char full[MAX_PATH];
        if (GetFullPathNameA(dir.c_str(), MAX_PATH, full, nullptr)) g_dir = full;
        else g_dir = dir;
        // strip trailing backslash
        while (g_dir.size() > 3 && g_dir.back() == '\\') g_dir.pop_back();
    }

    SOCKET srv = ::socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    if (srv == INVALID_SOCKET) { std::fprintf(stderr, "socket failed\n"); return 1; }
    int yes = 1;
    ::setsockopt(srv, SOL_SOCKET, SO_REUSEADDR, (const char*)&yes, sizeof yes);

    sockaddr_in a{};
    a.sin_family = AF_INET;
    a.sin_port = htons((u_short)port);
    a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);          // loopback only
    if (::bind(srv, (sockaddr*)&a, sizeof a) == SOCKET_ERROR) {
        std::fprintf(stderr, "cannot bind 127.0.0.1:%d (in use?)\n", port);
        return 1;
    }
    if (::listen(srv, 32) == SOCKET_ERROR) { std::fprintf(stderr, "listen failed\n"); return 1; }

    char url[128];
    std::snprintf(url, sizeof url, "http://127.0.0.1:%d/", port);
    std::printf("flac2dsf web UI: %s\n", url);
    if (!g_dir.empty()) std::printf("  local folder: %s\n", g_dir.c_str());
    std::printf("  Ctrl-C to stop\n\n");
    fflush(stdout);

    if (openBrowser) ShellExecuteA(nullptr, "open", url, nullptr, nullptr, SW_SHOWNORMAL);

    // one sweep at startup reclaims whatever the previous session left behind,
    // then every 5 min while the server runs.  Same 60 min floor as the loop:
    // a second server instance may be mid-conversion in one of these dirs, and
    // g_tmpLive only knows about this process's own jobs.
    std::thread([]() {
        sweepTemp(60);
        janitorThread();
    }).detach();

    std::vector<std::thread> workers;
    for (;;) {
        SOCKET c = ::accept(srv, nullptr, nullptr);
        if (c == INVALID_SOCKET) {
            // A client that resets a connection can make accept() fail; that is
            // not fatal - keep serving.  Only a dead listener ends the loop.
            // WSAENOBUFS in particular is transient (Windows raises it when the
            // accept backlog is full, which a browser's poll loop can do), so
            // it must NOT end the loop: that turned a momentary stall into a
            // dead server and the page just showed "Failed to fetch".
            int e = WSAGetLastError();
            if (e == WSAEINVAL || e == WSAENOTSOCK)
                break;
            continue;
        }
        workers.emplace_back([c]() {
            // one bad request must never take the server down
            try {
                setsockopt(c, IPPROTO_TCP, TCP_NODELAY, (const char*)"\x01\x00\x00\x00", 4);
                DWORD t = 900 * 1000;
                setsockopt(c, SOL_SOCKET, SO_RCVTIMEO, (const char*)&t, sizeof t);
                handle(c);
            } catch (const std::exception& e) {
                std::printf("   request failed: %s\n", e.what()); std::fflush(stdout);
            } catch (...) {
                std::printf("   request failed: unknown exception\n"); std::fflush(stdout);
            }
            ::closesocket(c);
        });
        if (workers.size() > 32) {
            for (auto& t : workers) if (t.joinable()) t.detach();
            workers.clear();
        }
    }
    std::printf("   server: accept loop ended\n"); std::fflush(stdout);
    return 0;
}
