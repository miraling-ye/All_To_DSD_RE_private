0000e000  nop      
0000e004  adr      x0, #0x1f000
0000e008  b        #0x1da70
0000e00c  ret      
0000e010  b        #0xe00c
0000e014  paciasp  
0000e018  stp      x30, x19, [sp, #-0x10]!
0000e01c  xpaclri  
0000e020  mov      x0, x30
0000e024  bl       #0xe060
0000e028  tbz      w0, #0, #0xe054
0000e02c  nop      
0000e030  adr      x19, #0x772e
0000e034  mov      x0, x19
0000e038  bl       #0x1dfb0
0000e03c  mov      x2, x0
0000e040  mov      w0, #2
0000e044  mov      x1, x19
0000e048  ldp      x30, x19, [sp], #0x10
0000e04c  autiasp  
0000e050  b        #0x1dfc0
0000e054  ldp      x30, x19, [sp], #0x10
0000e058  autiasp  
0000e05c  ret      
0000e060  paciasp  
0000e064  stp      x30, x23, [sp, #-0x30]!
0000e068  stp      x22, x21, [sp, #0x10]
0000e06c  stp      x20, x19, [sp, #0x20]
0000e070  cbz      x0, #0xe088
0000e074  adrp     x22, #0x161000
0000e078  ldr      w20, [x22, #0x2a0]
0000e07c  cmp      w20, #0x14
0000e080  b.ls     #0xe09c
0000e084  mov      w0, wzr
0000e088  ldp      x20, x19, [sp, #0x20]
0000e08c  ldp      x22, x21, [sp, #0x10]
0000e090  ldp      x30, x23, [sp], #0x30
0000e094  autiasp  
0000e098  ret      
0000e09c  adrp     x21, #0x161000
0000e0a0  adrp     x23, #0x161000
0000e0a4  mov      x19, x0
0000e0a8  add      x21, x21, #0x2a0
0000e0ac  add      x23, x23, #0x2a8
0000e0b0  cbz      w20, #0xe0e0
0000e0b4  cmp      w20, #0x14
0000e0b8  b.eq     #0xe0e0
0000e0bc  mov      w8, w20
0000e0c0  mov      x9, x23
0000e0c4  ldr      x10, [x9]
0000e0c8  cbz      x10, #0xe0f8
0000e0cc  cmp      x10, x19
0000e0d0  b.eq     #0xe084
0000e0d4  add      x9, x9, #8
0000e0d8  subs     x8, x8, #1
0000e0dc  b.ne     #0xe0c4
0000e0e0  add      w1, w20, #1
0000e0e4  mov      w0, w20
0000e0e8  mov      x2, x21
0000e0ec  bl       #0xee00
0000e0f0  cmp      w0, w20
0000e0f4  b.eq     #0xe108
0000e0f8  ldr      w20, [x22, #0x2a0]
0000e0fc  cmp      w20, #0x15
0000e100  b.lo     #0xe0b0
0000e104  b        #0xe084
0000e108  cmp      w20, #0x14
0000e10c  b.ne     #0xe134
0000e110  adrp     x19, #0x6000
0000e114  add      x19, x19, #0x21f
0000e118  mov      x0, x19
0000e11c  bl       #0x1dfb0
0000e120  mov      x2, x0
0000e124  mov      w0, #2
0000e128  mov      x1, x19
0000e12c  bl       #0x1dfc0
0000e130  b        #0xe084
0000e134  add      x8, x21, w20, uxtw #3
0000e138  mov      w0, #1
0000e13c  str      x19, [x8, #8]
0000e140  ldp      x20, x19, [sp, #0x20]
0000e144  ldp      x22, x21, [sp, #0x10]
0000e148  ldp      x30, x23, [sp], #0x30
0000e14c  autiasp  
0000e150  ret      
0000e154  paciasp  
0000e158  stp      x30, x19, [sp, #-0x10]!
0000e15c  nop      
0000e160  adr      x19, #0x772e
0000e164  mov      x0, x19
0000e168  bl       #0x1dfb0
0000e16c  mov      x2, x0
0000e170  mov      w0, #2
0000e174  mov      x1, x19
0000e178  bl       #0x1dfc0
0000e17c  adrp     x8, #0x1f000
0000e180  ldr      x8, [x8, #0x428]
0000e184  cbz      x8, #0xe194
0000e188  adrp     x0, #0x6000
0000e18c  add      x0, x0, #0x1f2
0000e190  bl       #0x1dfd0
0000e194  bl       #0x1dfe0
0000e198  paciasp  
0000e19c  stp      x30, x19, [sp, #-0x10]!
0000e1a0  xpaclri  
0000e1a4  mov      x0, x30
0000e1a8  bl       #0xe060
0000e1ac  tbz      w0, #0, #0xe1d8
0000e1b0  adrp     x19, #0x7000
0000e1b4  add      x19, x19, #0x11e
0000e1b8  mov      x0, x19
0000e1bc  bl       #0x1dfb0
0000e1c0  mov      x2, x0
0000e1c4  mov      w0, #2
0000e1c8  mov      x1, x19
0000e1cc  ldp      x30, x19, [sp], #0x10
0000e1d0  autiasp  
0000e1d4  b        #0x1dfc0
0000e1d8  ldp      x30, x19, [sp], #0x10
0000e1dc  autiasp  
0000e1e0  ret      
0000e1e4  paciasp  
0000e1e8  stp      x30, x19, [sp, #-0x10]!
0000e1ec  adrp     x19, #0x7000
0000e1f0  add      x19, x19, #0x11e
0000e1f4  mov      x0, x19
0000e1f8  bl       #0x1dfb0
0000e1fc  mov      x2, x0
0000e200  mov      w0, #2
0000e204  mov      x1, x19
0000e208  bl       #0x1dfc0
0000e20c  adrp     x8, #0x1f000
0000e210  ldr      x8, [x8, #0x428]
0000e214  cbz      x8, #0xe224
0000e218  adrp     x0, #0x6000
0000e21c  add      x0, x0, #0xc4f
0000e220  bl       #0x1dfd0
0000e224  bl       #0x1dfe0
0000e228  paciasp  
0000e22c  stp      x30, x19, [sp, #-0x10]!
0000e230  xpaclri  
0000e234  mov      x0, x30
0000e238  bl       #0xe060
0000e23c  tbz      w0, #0, #0xe268
0000e240  adrp     x19, #0x6000
0000e244  add      x19, x19, #0x732
0000e248  mov      x0, x19
0000e24c  bl       #0x1dfb0
0000e250  mov      x2, x0
0000e254  mov      w0, #2
0000e258  mov      x1, x19
0000e25c  ldp      x30, x19, [sp], #0x10
0000e260  autiasp  
0000e264  b        #0x1dfc0
0000e268  ldp      x30, x19, [sp], #0x10
0000e26c  autiasp  
0000e270  ret      
0000e274  paciasp  
0000e278  stp      x30, x19, [sp, #-0x10]!
0000e27c  adrp     x19, #0x6000
0000e280  add      x19, x19, #0x732
0000e284  mov      x0, x19
0000e288  bl       #0x1dfb0
0000e28c  mov      x2, x0
0000e290  mov      w0, #2
0000e294  mov      x1, x19
0000e298  bl       #0x1dfc0
0000e29c  adrp     x8, #0x1f000
0000e2a0  ldr      x8, [x8, #0x428]
0000e2a4  cbz      x8, #0xe2b4
0000e2a8  adrp     x0, #0x5000
0000e2ac  add      x0, x0, #0xf68
0000e2b0  bl       #0x1dfd0
0000e2b4  bl       #0x1dfe0
0000e2b8  paciasp  
0000e2bc  stp      x30, x19, [sp, #-0x10]!
0000e2c0  xpaclri  
0000e2c4  mov      x0, x30
0000e2c8  bl       #0xe060
0000e2cc  tbz      w0, #0, #0xe2f8
0000e2d0  adrp     x19, #0x6000
0000e2d4  add      x19, x19, #0x637
0000e2d8  mov      x0, x19
0000e2dc  bl       #0x1dfb0
0000e2e0  mov      x2, x0
0000e2e4  mov      w0, #2
0000e2e8  mov      x1, x19
0000e2ec  ldp      x30, x19, [sp], #0x10
0000e2f0  autiasp  
0000e2f4  b        #0x1dfc0
0000e2f8  ldp      x30, x19, [sp], #0x10
0000e2fc  autiasp  
0000e300  ret      
0000e304  paciasp  
0000e308  stp      x30, x19, [sp, #-0x10]!
0000e30c  adrp     x19, #0x6000
0000e310  add      x19, x19, #0x637
0000e314  mov      x0, x19
0000e318  bl       #0x1dfb0
0000e31c  mov      x2, x0
0000e320  mov      w0, #2
0000e324  mov      x1, x19
0000e328  bl       #0x1dfc0
0000e32c  adrp     x8, #0x1f000
0000e330  ldr      x8, [x8, #0x428]
0000e334  cbz      x8, #0xe344
0000e338  adrp     x0, #0x7000
0000e33c  add      x0, x0, #0x321
0000e340  bl       #0x1dfd0
0000e344  bl       #0x1dfe0
0000e348  paciasp  
0000e34c  stp      x30, x19, [sp, #-0x10]!
0000e350  xpaclri  
0000e354  mov      x0, x30
0000e358  bl       #0xe060
0000e35c  tbz      w0, #0, #0xe388
0000e360  adrp     x19, #0x7000
0000e364  add      x19, x19, #0x574
0000e368  mov      x0, x19
0000e36c  bl       #0x1dfb0
0000e370  mov      x2, x0
0000e374  mov      w0, #2
0000e378  mov      x1, x19
0000e37c  ldp      x30, x19, [sp], #0x10
0000e380  autiasp  
0000e384  b        #0x1dfc0
0000e388  ldp      x30, x19, [sp], #0x10
0000e38c  autiasp  
0000e390  ret      
0000e394  paciasp  
0000e398  stp      x30, x19, [sp, #-0x10]!
0000e39c  adrp     x19, #0x7000
0000e3a0  add      x19, x19, #0x574
0000e3a4  mov      x0, x19
0000e3a8  bl       #0x1dfb0
0000e3ac  mov      x2, x0
0000e3b0  mov      w0, #2
0000e3b4  mov      x1, x19
0000e3b8  bl       #0x1dfc0
0000e3bc  adrp     x8, #0x1f000
0000e3c0  ldr      x8, [x8, #0x428]
0000e3c4  cbz      x8, #0xe3d4
0000e3c8  adrp     x0, #0x6000
0000e3cc  add      x0, x0, #0x126
0000e3d0  bl       #0x1dfd0
0000e3d4  bl       #0x1dfe0
0000e3d8  paciasp  
0000e3dc  stp      x30, x19, [sp, #-0x10]!
0000e3e0  xpaclri  
0000e3e4  mov      x0, x30
0000e3e8  bl       #0xe060
0000e3ec  tbz      w0, #0, #0xe418
0000e3f0  adrp     x19, #0x7000
0000e3f4  add      x19, x19, #0x335
0000e3f8  mov      x0, x19
0000e3fc  bl       #0x1dfb0
0000e400  mov      x2, x0
0000e404  mov      w0, #2
0000e408  mov      x1, x19
0000e40c  ldp      x30, x19, [sp], #0x10
0000e410  autiasp  
0000e414  b        #0x1dfc0
0000e418  ldp      x30, x19, [sp], #0x10
0000e41c  autiasp  
0000e420  ret      
0000e424  paciasp  
0000e428  stp      x30, x19, [sp, #-0x10]!
0000e42c  adrp     x19, #0x7000
0000e430  add      x19, x19, #0x335
0000e434  mov      x0, x19
0000e438  bl       #0x1dfb0
0000e43c  mov      x2, x0
0000e440  mov      w0, #2
0000e444  mov      x1, x19
0000e448  bl       #0x1dfc0
0000e44c  adrp     x8, #0x1f000
0000e450  ldr      x8, [x8, #0x428]
0000e454  cbz      x8, #0xe464
0000e458  adrp     x0, #0x6000
0000e45c  add      x0, x0, #0xc6b
0000e460  bl       #0x1dfd0
0000e464  bl       #0x1dfe0
0000e468  paciasp  
0000e46c  stp      x30, x19, [sp, #-0x10]!
0000e470  xpaclri  
0000e474  mov      x0, x30
0000e478  bl       #0xe060
0000e47c  tbz      w0, #0, #0xe4a8
0000e480  adrp     x19, #0x6000
0000e484  add      x19, x19, #0xd20
0000e488  mov      x0, x19
0000e48c  bl       #0x1dfb0
0000e490  mov      x2, x0
0000e494  mov      w0, #2
0000e498  mov      x1, x19
0000e49c  ldp      x30, x19, [sp], #0x10
0000e4a0  autiasp  
0000e4a4  b        #0x1dfc0
0000e4a8  ldp      x30, x19, [sp], #0x10
0000e4ac  autiasp  
0000e4b0  ret      
0000e4b4  paciasp  
0000e4b8  stp      x30, x19, [sp, #-0x10]!
0000e4bc  adrp     x19, #0x6000
0000e4c0  add      x19, x19, #0xd20
0000e4c4  mov      x0, x19
0000e4c8  bl       #0x1dfb0
0000e4cc  mov      x2, x0
0000e4d0  mov      w0, #2
0000e4d4  mov      x1, x19
0000e4d8  bl       #0x1dfc0
0000e4dc  adrp     x8, #0x1f000
0000e4e0  ldr      x8, [x8, #0x428]
0000e4e4  cbz      x8, #0xe4f4
0000e4e8  adrp     x0, #0x7000
0000e4ec  add      x0, x0, #0xa76
0000e4f0  bl       #0x1dfd0
0000e4f4  bl       #0x1dfe0
0000e4f8  paciasp  
0000e4fc  stp      x30, x19, [sp, #-0x10]!
0000e500  xpaclri  
0000e504  mov      x0, x30
0000e508  bl       #0xe060
0000e50c  tbz      w0, #0, #0xe538
0000e510  adrp     x19, #0x7000
0000e514  add      x19, x19, #0xd39
0000e518  mov      x0, x19
0000e51c  bl       #0x1dfb0
0000e520  mov      x2, x0
0000e524  mov      w0, #2
0000e528  mov      x1, x19
0000e52c  ldp      x30, x19, [sp], #0x10
0000e530  autiasp  
0000e534  b        #0x1dfc0
0000e538  ldp      x30, x19, [sp], #0x10
0000e53c  autiasp  
0000e540  ret      
0000e544  paciasp  
0000e548  stp      x30, x19, [sp, #-0x10]!
0000e54c  adrp     x19, #0x7000
0000e550  add      x19, x19, #0xd39
0000e554  mov      x0, x19
0000e558  bl       #0x1dfb0
0000e55c  mov      x2, x0
0000e560  mov      w0, #2
0000e564  mov      x1, x19
0000e568  bl       #0x1dfc0
0000e56c  adrp     x8, #0x1f000
0000e570  ldr      x8, [x8, #0x428]
0000e574  cbz      x8, #0xe584
0000e578  adrp     x0, #0x7000
0000e57c  add      x0, x0, #0x4bb
0000e580  bl       #0x1dfd0
0000e584  bl       #0x1dfe0
0000e588  paciasp  
0000e58c  stp      x30, x19, [sp, #-0x10]!
0000e590  xpaclri  
0000e594  mov      x0, x30
0000e598  bl       #0xe060
0000e59c  tbz      w0, #0, #0xe5c8
0000e5a0  adrp     x19, #0x5000
0000e5a4  add      x19, x19, #0xf7c
0000e5a8  mov      x0, x19
0000e5ac  bl       #0x1dfb0
0000e5b0  mov      x2, x0
0000e5b4  mov      w0, #2
0000e5b8  mov      x1, x19
0000e5bc  ldp      x30, x19, [sp], #0x10
0000e5c0  autiasp  
0000e5c4  b        #0x1dfc0
0000e5c8  ldp      x30, x19, [sp], #0x10
0000e5cc  autiasp  
0000e5d0  ret      
0000e5d4  paciasp  
0000e5d8  stp      x30, x19, [sp, #-0x10]!
0000e5dc  adrp     x19, #0x5000
0000e5e0  add      x19, x19, #0xf7c
0000e5e4  mov      x0, x19
0000e5e8  bl       #0x1dfb0
0000e5ec  mov      x2, x0
0000e5f0  mov      w0, #2
0000e5f4  mov      x1, x19
0000e5f8  bl       #0x1dfc0
0000e5fc  adrp     x8, #0x1f000
0000e600  ldr      x8, [x8, #0x428]
0000e604  cbz      x8, #0xe614
0000e608  adrp     x0, #0x7000
0000e60c  add      x0, x0, #0x34d
0000e610  bl       #0x1dfd0
0000e614  bl       #0x1dfe0
0000e618  paciasp  
0000e61c  stp      x30, x19, [sp, #-0x10]!
0000e620  xpaclri  
0000e624  mov      x0, x30
0000e628  bl       #0xe060
0000e62c  tbz      w0, #0, #0xe658
0000e630  adrp     x19, #0x6000
0000e634  add      x19, x19, #0xd38
0000e638  mov      x0, x19
0000e63c  bl       #0x1dfb0
0000e640  mov      x2, x0
0000e644  mov      w0, #2
0000e648  mov      x1, x19
0000e64c  ldp      x30, x19, [sp], #0x10
0000e650  autiasp  
0000e654  b        #0x1dfc0
0000e658  ldp      x30, x19, [sp], #0x10
0000e65c  autiasp  
0000e660  ret      
0000e664  paciasp  
0000e668  stp      x30, x19, [sp, #-0x10]!
0000e66c  xpaclri  
0000e670  mov      x0, x30
0000e674  bl       #0xe060
0000e678  tbz      w0, #0, #0xe6a4
0000e67c  adrp     x19, #0x6000
0000e680  add      x19, x19, #0x2f6
0000e684  mov      x0, x19
0000e688  bl       #0x1dfb0
0000e68c  mov      x2, x0
0000e690  mov      w0, #2
0000e694  mov      x1, x19
0000e698  ldp      x30, x19, [sp], #0x10
0000e69c  autiasp  
0000e6a0  b        #0x1dfc0
0000e6a4  ldp      x30, x19, [sp], #0x10
0000e6a8  autiasp  
0000e6ac  ret      
0000e6b0  paciasp  
0000e6b4  stp      x30, x19, [sp, #-0x10]!
0000e6b8  xpaclri  
0000e6bc  mov      x0, x30
0000e6c0  bl       #0xe060
0000e6c4  tbz      w0, #0, #0xe6f0
0000e6c8  adrp     x19, #0x7000
0000e6cc  add      x19, x19, #0xa8d
0000e6d0  mov      x0, x19
0000e6d4  bl       #0x1dfb0
0000e6d8  mov      x2, x0
0000e6dc  mov      w0, #2
0000e6e0  mov      x1, x19
0000e6e4  ldp      x30, x19, [sp], #0x10
0000e6e8  autiasp  
0000e6ec  b        #0x1dfc0
0000e6f0  ldp      x30, x19, [sp], #0x10
0000e6f4  autiasp  
0000e6f8  ret      
0000e6fc  paciasp  
0000e700  stp      x30, x19, [sp, #-0x10]!
0000e704  adrp     x19, #0x7000
0000e708  add      x19, x19, #0xa8d
0000e70c  mov      x0, x19
0000e710  bl       #0x1dfb0
0000e714  mov      x2, x0
0000e718  mov      w0, #2
0000e71c  mov      x1, x19
0000e720  bl       #0x1dfc0
0000e724  adrp     x8, #0x1f000
0000e728  ldr      x8, [x8, #0x428]
0000e72c  cbz      x8, #0xe73c
0000e730  adrp     x0, #0x6000
0000e734  add      x0, x0, #0x4cf
0000e738  bl       #0x1dfd0
0000e73c  bl       #0x1dfe0
0000e740  paciasp  
0000e744  stp      x30, x19, [sp, #-0x10]!
0000e748  xpaclri  
0000e74c  mov      x0, x30
0000e750  bl       #0xe060
0000e754  tbz      w0, #0, #0xe780
0000e758  adrp     x19, #0x6000
0000e75c  add      x19, x19, #0xe8e
0000e760  mov      x0, x19
0000e764  bl       #0x1dfb0
0000e768  mov      x2, x0
0000e76c  mov      w0, #2
0000e770  mov      x1, x19
0000e774  ldp      x30, x19, [sp], #0x10
0000e778  autiasp  
0000e77c  b        #0x1dfc0
0000e780  ldp      x30, x19, [sp], #0x10
0000e784  autiasp  
0000e788  ret      
0000e78c  paciasp  
0000e790  stp      x30, x19, [sp, #-0x10]!
0000e794  adrp     x19, #0x6000
0000e798  add      x19, x19, #0xe8e
0000e79c  mov      x0, x19
0000e7a0  bl       #0x1dfb0
0000e7a4  mov      x2, x0
0000e7a8  mov      w0, #2
0000e7ac  mov      x1, x19
0000e7b0  bl       #0x1dfc0
0000e7b4  adrp     x8, #0x1f000
0000e7b8  ldr      x8, [x8, #0x428]
0000e7bc  cbz      x8, #0xe7cc
0000e7c0  adrp     x0, #0x7000
0000e7c4  add      x0, x0, #0xd55
0000e7c8  bl       #0x1dfd0
0000e7cc  bl       #0x1dfe0
0000e7d0  paciasp  
0000e7d4  stp      x30, x19, [sp, #-0x10]!
0000e7d8  xpaclri  
0000e7dc  mov      x0, x30
0000e7e0  bl       #0xe060
0000e7e4  tbz      w0, #0, #0xe810
0000e7e8  adrp     x19, #0x6000
0000e7ec  add      x19, x19, #0xc82
0000e7f0  mov      x0, x19
0000e7f4  bl       #0x1dfb0
0000e7f8  mov      x2, x0
0000e7fc  mov      w0, #2
0000e800  mov      x1, x19
0000e804  ldp      x30, x19, [sp], #0x10
0000e808  autiasp  
0000e80c  b        #0x1dfc0
0000e810  ldp      x30, x19, [sp], #0x10
0000e814  autiasp  
0000e818  ret      
0000e81c  paciasp  
0000e820  stp      x30, x19, [sp, #-0x10]!
0000e824  adrp     x19, #0x6000
0000e828  add      x19, x19, #0xc82
0000e82c  mov      x0, x19
0000e830  bl       #0x1dfb0
0000e834  mov      x2, x0
0000e838  mov      w0, #2
0000e83c  mov      x1, x19
0000e840  bl       #0x1dfc0
0000e844  adrp     x8, #0x1f000
0000e848  ldr      x8, [x8, #0x428]
0000e84c  cbz      x8, #0xe85c
0000e850  adrp     x0, #0x7000
0000e854  add      x0, x0, #0x1e
0000e858  bl       #0x1dfd0
0000e85c  bl       #0x1dfe0
0000e860  paciasp  
0000e864  stp      x30, x19, [sp, #-0x10]!
0000e868  xpaclri  
0000e86c  mov      x0, x30
0000e870  bl       #0xe060
0000e874  tbz      w0, #0, #0xe8a0
0000e878  adrp     x19, #0x7000
0000e87c  add      x19, x19, #0x362
0000e880  mov      x0, x19
0000e884  bl       #0x1dfb0
0000e888  mov      x2, x0
0000e88c  mov      w0, #2
0000e890  mov      x1, x19
0000e894  ldp      x30, x19, [sp], #0x10
0000e898  autiasp  
0000e89c  b        #0x1dfc0
0000e8a0  ldp      x30, x19, [sp], #0x10
0000e8a4  autiasp  
0000e8a8  ret      
0000e8ac  paciasp  
0000e8b0  stp      x30, x19, [sp, #-0x10]!
0000e8b4  adrp     x19, #0x7000
0000e8b8  add      x19, x19, #0x362
0000e8bc  mov      x0, x19
0000e8c0  bl       #0x1dfb0
0000e8c4  mov      x2, x0
0000e8c8  mov      w0, #2
0000e8cc  mov      x1, x19
0000e8d0  bl       #0x1dfc0
0000e8d4  adrp     x8, #0x1f000
0000e8d8  ldr      x8, [x8, #0x428]
0000e8dc  cbz      x8, #0xe8ec
0000e8e0  adrp     x0, #0x5000
0000e8e4  add      x0, x0, #0xf92
0000e8e8  bl       #0x1dfd0
0000e8ec  bl       #0x1dfe0
0000e8f0  paciasp  
0000e8f4  stp      x30, x19, [sp, #-0x10]!
0000e8f8  xpaclri  
0000e8fc  mov      x0, x30
0000e900  bl       #0xe060
0000e904  tbz      w0, #0, #0xe930
0000e908  adrp     x19, #0x7000
0000e90c  add      x19, x19, #0xaac
0000e910  mov      x0, x19
0000e914  bl       #0x1dfb0
0000e918  mov      x2, x0
0000e91c  mov      w0, #2
0000e920  mov      x1, x19
0000e924  ldp      x30, x19, [sp], #0x10
0000e928  autiasp  
0000e92c  b        #0x1dfc0
0000e930  ldp      x30, x19, [sp], #0x10
0000e934  autiasp  
0000e938  ret      
0000e93c  paciasp  
0000e940  stp      x30, x19, [sp, #-0x10]!
0000e944  adrp     x19, #0x7000
0000e948  add      x19, x19, #0xaac
0000e94c  mov      x0, x19
0000e950  bl       #0x1dfb0
0000e954  mov      x2, x0
0000e958  mov      w0, #2
0000e95c  mov      x1, x19
0000e960  bl       #0x1dfc0
0000e964  adrp     x8, #0x1f000
0000e968  ldr      x8, [x8, #0x428]
0000e96c  cbz      x8, #0xe97c
0000e970  adrp     x0, #0x6000
0000e974  add      x0, x0, #0x9ec
0000e978  bl       #0x1dfd0
0000e97c  bl       #0x1dfe0
0000e980  paciasp  
0000e984  stp      x30, x19, [sp, #-0x10]!
0000e988  xpaclri  
0000e98c  mov      x0, x30
0000e990  bl       #0xe060
0000e994  tbz      w0, #0, #0xe9c0
0000e998  adrp     x19, #0x6000
0000e99c  add      x19, x19, #0x8a4
0000e9a0  mov      x0, x19
0000e9a4  bl       #0x1dfb0
0000e9a8  mov      x2, x0
0000e9ac  mov      w0, #2
0000e9b0  mov      x1, x19
0000e9b4  ldp      x30, x19, [sp], #0x10
0000e9b8  autiasp  
0000e9bc  b        #0x1dfc0
0000e9c0  ldp      x30, x19, [sp], #0x10
0000e9c4  autiasp  
0000e9c8  ret      
0000e9cc  paciasp  
0000e9d0  stp      x30, x19, [sp, #-0x10]!
0000e9d4  adrp     x19, #0x6000
0000e9d8  add      x19, x19, #0x8a4
0000e9dc  mov      x0, x19
0000e9e0  bl       #0x1dfb0
0000e9e4  mov      x2, x0
0000e9e8  mov      w0, #2
0000e9ec  mov      x1, x19
0000e9f0  bl       #0x1dfc0
0000e9f4  adrp     x8, #0x1f000
0000e9f8  ldr      x8, [x8, #0x428]
0000e9fc  cbz      x8, #0xea0c
0000ea00  adrp     x0, #0x6000
0000ea04  add      x0, x0, #0x8c3
0000ea08  bl       #0x1dfd0
0000ea0c  bl       #0x1dfe0
0000ea10  paciasp  
0000ea14  stp      x30, x19, [sp, #-0x10]!
0000ea18  xpaclri  
0000ea1c  mov      x0, x30
0000ea20  bl       #0xe060
0000ea24  tbz      w0, #0, #0xea50
0000ea28  adrp     x19, #0x5000
0000ea2c  add      x19, x19, #0xfa9
0000ea30  mov      x0, x19
0000ea34  bl       #0x1dfb0
0000ea38  mov      x2, x0
0000ea3c  mov      w0, #2
0000ea40  mov      x1, x19
0000ea44  ldp      x30, x19, [sp], #0x10
0000ea48  autiasp  
0000ea4c  b        #0x1dfc0
0000ea50  ldp      x30, x19, [sp], #0x10
0000ea54  autiasp  
0000ea58  ret      
0000ea5c  paciasp  
0000ea60  stp      x30, x19, [sp, #-0x10]!
0000ea64  adrp     x19, #0x5000
0000ea68  add      x19, x19, #0xfa9
0000ea6c  mov      x0, x19
0000ea70  bl       #0x1dfb0
0000ea74  mov      x2, x0
0000ea78  mov      w0, #2
0000ea7c  mov      x1, x19
0000ea80  bl       #0x1dfc0
0000ea84  adrp     x8, #0x1f000
0000ea88  ldr      x8, [x8, #0x428]
0000ea8c  cbz      x8, #0xea9c
0000ea90  adrp     x0, #0x7000
0000ea94  add      x0, x0, #0x6df
0000ea98  bl       #0x1dfd0
0000ea9c  bl       #0x1dfe0
0000eaa0  paciasp  
0000eaa4  stp      x30, x19, [sp, #-0x10]!
0000eaa8  xpaclri  
0000eaac  mov      x0, x30
0000eab0  bl       #0xe060
0000eab4  tbz      w0, #0, #0xeae0
0000eab8  adrp     x19, #0x6000
0000eabc  add      x19, x19, #0xfa0
0000eac0  mov      x0, x19
0000eac4  bl       #0x1dfb0
0000eac8  mov      x2, x0
0000eacc  mov      w0, #2
0000ead0  mov      x1, x19
0000ead4  ldp      x30, x19, [sp], #0x10
0000ead8  autiasp  
0000eadc  b        #0x1dfc0
0000eae0  ldp      x30, x19, [sp], #0x10
0000eae4  autiasp  
0000eae8  ret      
0000eaec  paciasp  
0000eaf0  stp      x30, x19, [sp, #-0x10]!
0000eaf4  adrp     x19, #0x6000
0000eaf8  add      x19, x19, #0xfa0
0000eafc  mov      x0, x19
0000eb00  bl       #0x1dfb0
0000eb04  mov      x2, x0
0000eb08  mov      w0, #2
0000eb0c  mov      x1, x19
0000eb10  bl       #0x1dfc0
0000eb14  adrp     x8, #0x1f000
0000eb18  ldr      x8, [x8, #0x428]
0000eb1c  cbz      x8, #0xeb2c
0000eb20  adrp     x0, #0x6000
0000eb24  add      x0, x0, #0x41b
0000eb28  bl       #0x1dfd0
0000eb2c  bl       #0x1dfe0
0000eb30  paciasp  
0000eb34  stp      x30, x19, [sp, #-0x10]!
0000eb38  xpaclri  
0000eb3c  mov      x0, x30
0000eb40  bl       #0xe060
0000eb44  tbz      w0, #0, #0xeb70
0000eb48  adrp     x19, #0x6000
0000eb4c  add      x19, x19, #0x30d
0000eb50  mov      x0, x19
0000eb54  bl       #0x1dfb0
0000eb58  mov      x2, x0
0000eb5c  mov      w0, #2
0000eb60  mov      x1, x19
0000eb64  ldp      x30, x19, [sp], #0x10
0000eb68  autiasp  
0000eb6c  b        #0x1dfc0
0000eb70  ldp      x30, x19, [sp], #0x10
0000eb74  autiasp  
0000eb78  ret      
0000eb7c  paciasp  
0000eb80  stp      x30, x19, [sp, #-0x10]!
0000eb84  adrp     x19, #0x6000
0000eb88  add      x19, x19, #0x30d
0000eb8c  mov      x0, x19
0000eb90  bl       #0x1dfb0
0000eb94  mov      x2, x0
0000eb98  mov      w0, #2
0000eb9c  mov      x1, x19
0000eba0  bl       #0x1dfc0
0000eba4  adrp     x8, #0x1f000
0000eba8  ldr      x8, [x8, #0x428]
0000ebac  cbz      x8, #0xebbc
0000ebb0  adrp     x0, #0x7000
0000ebb4  add      x0, x0, #0x37a
0000ebb8  bl       #0x1dfd0
0000ebbc  bl       #0x1dfe0
0000ebc0  paciasp  
0000ebc4  stp      x30, x19, [sp, #-0x10]!
0000ebc8  xpaclri  
0000ebcc  mov      x0, x30
0000ebd0  bl       #0xe060
0000ebd4  tbz      w0, #0, #0xec00
0000ebd8  adrp     x19, #0x6000
0000ebdc  add      x19, x19, #0x207
0000ebe0  mov      x0, x19
0000ebe4  bl       #0x1dfb0
0000ebe8  mov      x2, x0
0000ebec  mov      w0, #2
0000ebf0  mov      x1, x19
0000ebf4  ldp      x30, x19, [sp], #0x10
0000ebf8  autiasp  
0000ebfc  b        #0x1dfc0
0000ec00  ldp      x30, x19, [sp], #0x10
0000ec04  autiasp  
0000ec08  ret      
0000ec0c  paciasp  
0000ec10  stp      x30, x19, [sp, #-0x10]!
0000ec14  adrp     x19, #0x6000
0000ec18  add      x19, x19, #0x207
0000ec1c  mov      x0, x19
0000ec20  bl       #0x1dfb0
0000ec24  mov      x2, x0
0000ec28  mov      w0, #2
0000ec2c  mov      x1, x19
0000ec30  bl       #0x1dfc0
0000ec34  adrp     x8, #0x1f000
0000ec38  ldr      x8, [x8, #0x428]
0000ec3c  cbz      x8, #0xec4c
0000ec40  adrp     x0, #0x6000
0000ec44  add      x0, x0, #0x42e
0000ec48  bl       #0x1dfd0
0000ec4c  bl       #0x1dfe0
0000ec50  paciasp  
0000ec54  stp      x30, x19, [sp, #-0x10]!
0000ec58  xpaclri  
0000ec5c  mov      x0, x30
0000ec60  bl       #0xe060
0000ec64  tbz      w0, #0, #0xec90
0000ec68  adrp     x19, #0x5000
0000ec6c  add      x19, x19, #0xfc5
0000ec70  mov      x0, x19
0000ec74  bl       #0x1dfb0
0000ec78  mov      x2, x0
0000ec7c  mov      w0, #2
0000ec80  mov      x1, x19
0000ec84  ldp      x30, x19, [sp], #0x10
0000ec88  autiasp  
0000ec8c  b        #0x1dfc0
0000ec90  ldp      x30, x19, [sp], #0x10
0000ec94  autiasp  
0000ec98  ret      
0000ec9c  paciasp  
0000eca0  stp      x30, x19, [sp, #-0x10]!
0000eca4  adrp     x19, #0x5000
0000eca8  add      x19, x19, #0xfc5
0000ecac  mov      x0, x19
0000ecb0  bl       #0x1dfb0
0000ecb4  mov      x2, x0
0000ecb8  mov      w0, #2
0000ecbc  mov      x1, x19
0000ecc0  bl       #0x1dfc0
0000ecc4  adrp     x8, #0x1f000
0000ecc8  ldr      x8, [x8, #0x428]
0000eccc  cbz      x8, #0xecdc
0000ecd0  adrp     x0, #0x7000
0000ecd4  add      x0, x0, #0x390
0000ecd8  bl       #0x1dfd0
0000ecdc  bl       #0x1dfe0
0000ece0  paciasp  
0000ece4  stp      x30, x19, [sp, #-0x10]!
0000ece8  xpaclri  
0000ecec  mov      x0, x30
0000ecf0  bl       #0xe060
0000ecf4  tbz      w0, #0, #0xed20
0000ecf8  adrp     x19, #0x7000
0000ecfc  add      x19, x19, #0x813
0000ed00  mov      x0, x19
0000ed04  bl       #0x1dfb0
0000ed08  mov      x2, x0
0000ed0c  mov      w0, #2
0000ed10  mov      x1, x19
0000ed14  ldp      x30, x19, [sp], #0x10
0000ed18  autiasp  
0000ed1c  b        #0x1dfc0
0000ed20  ldp      x30, x19, [sp], #0x10
0000ed24  autiasp  
0000ed28  ret      
0000ed2c  paciasp  
0000ed30  stp      x30, x19, [sp, #-0x10]!
0000ed34  adrp     x19, #0x7000
0000ed38  add      x19, x19, #0x813
0000ed3c  mov      x0, x19
0000ed40  bl       #0x1dfb0
0000ed44  mov      x2, x0
0000ed48  mov      w0, #2
0000ed4c  mov      x1, x19
0000ed50  bl       #0x1dfc0
0000ed54  adrp     x8, #0x1f000
0000ed58  ldr      x8, [x8, #0x428]
0000ed5c  cbz      x8, #0xed6c
0000ed60  adrp     x0, #0x6000
0000ed64  add      x0, x0, #0xa05
0000ed68  bl       #0x1dfd0
0000ed6c  bl       #0x1dfe0
0000ed70  paciasp  
0000ed74  stp      x30, x19, [sp, #-0x10]!
0000ed78  xpaclri  
0000ed7c  mov      x0, x30
0000ed80  bl       #0xe060
0000ed84  tbz      w0, #0, #0xedb0
0000ed88  adrp     x19, #0x7000
0000ed8c  add      x19, x19, #0x589
0000ed90  mov      x0, x19
0000ed94  bl       #0x1dfb0
0000ed98  mov      x2, x0
0000ed9c  mov      w0, #2
0000eda0  mov      x1, x19
0000eda4  ldp      x30, x19, [sp], #0x10
0000eda8  autiasp  
0000edac  b        #0x1dfc0
0000edb0  ldp      x30, x19, [sp], #0x10
0000edb4  autiasp  
0000edb8  ret      
0000edbc  paciasp  
0000edc0  stp      x30, x19, [sp, #-0x10]!
0000edc4  adrp     x19, #0x7000
0000edc8  add      x19, x19, #0x589
0000edcc  mov      x0, x19
0000edd0  bl       #0x1dfb0
0000edd4  mov      x2, x0
0000edd8  mov      w0, #2
0000eddc  mov      x1, x19
0000ede0  bl       #0x1dfc0
0000ede4  adrp     x8, #0x1f000
0000ede8  ldr      x8, [x8, #0x428]
0000edec  cbz      x8, #0xedfc
0000edf0  adrp     x0, #0x7000
0000edf4  add      x0, x0, #0x5a0
0000edf8  bl       #0x1dfd0
0000edfc  bl       #0x1dfe0
0000ee00  bti      c
0000ee04  adrp     x16, #0x161000
0000ee08  ldrb     w16, [x16, #0x348]
0000ee0c  cbz      w16, #0xee18
0000ee10  casal    w0, w1, [x2]
0000ee14  ret      
0000ee18  mov      w16, w0
0000ee1c  ldaxr    w0, [x2]
0000ee20  cmp      w0, w16
0000ee24  b.ne     #0xee30
0000ee28  stlxr    w17, w1, [x2]
0000ee2c  cbnz     w17, #0xee1c
0000ee30  ret      
0000ee34  paciasp  
0000ee38  sub      sp, sp, #0x70
0000ee3c  stp      x30, x19, [sp, #0x60]
0000ee40  mov      w0, #0x10
0000ee44  bl       #0x1dff0
0000ee48  mov      x19, x0
0000ee4c  tbnz     w19, #8, #0xee6c
0000ee50  mov      w8, wzr
0000ee54  ldp      x30, x19, [sp, #0x60]
0000ee58  adrp     x9, #0x161000
0000ee5c  strb     w8, [x9, #0x348]
0000ee60  add      sp, sp, #0x70
0000ee64  autiasp  
0000ee68  ret      
0000ee6c  adrp     x0, #0x7000
0000ee70  add      x1, sp, #4
0000ee74  add      x0, x0, #0x91b
0000ee78  bl       #0x1e000
0000ee7c  cmp      w0, #1
0000ee80  b.lt     #0xeeac
0000ee84  adrp     x1, #0x6000
0000ee88  add      x0, sp, #4
0000ee8c  add      x1, x1, #0x445
0000ee90  mov      w2, #0xa
0000ee94  and      x8, x19, #0x100
0000ee98  lsr      x19, x8, #8
0000ee9c  bl       #0x1e010
0000eea0  cmp      w0, #0
0000eea4  csel     w8, wzr, w19, eq
0000eea8  b        #0xeeb0
0000eeac  ubfx     x8, x19, #8, #1
0000eeb0  cmp      w8, #0
0000eeb4  cset     w8, ne
0000eeb8  ldp      x30, x19, [sp, #0x60]
0000eebc  adrp     x9, #0x161000
0000eec0  strb     w8, [x9, #0x348]
0000eec4  add      sp, sp, #0x70
0000eec8  autiasp  
0000eecc  ret      
0000eed0  stp      x29, x30, [sp, #-0x10]!
0000eed4  mov      x29, sp
0000eed8  cbz      x0, #0xeef0
0000eedc  ldrb     w8, [x0]
0000eee0  cmp      w8, #5
0000eee4  b.lo     #0xeef0
0000eee8  ldp      x29, x30, [sp], #0x10
0000eeec  ret      
0000eef0  mov      w0, #2
0000eef4  bl       #0x1dfe0
0000eef8  stp      x29, x30, [sp, #-0x60]!
0000eefc  str      x27, [sp, #0x10]
0000ef00  mov      x29, sp
0000ef04  stp      x26, x25, [sp, #0x20]
0000ef08  stp      x24, x23, [sp, #0x30]
0000ef0c  stp      x22, x21, [sp, #0x40]
0000ef10  stp      x20, x19, [sp, #0x50]
0000ef14  adrp     x19, #0x7000
0000ef18  adrp     x20, #0x7000
0000ef1c  adrp     x21, #0x6000
0000ef20  adrp     x22, #0x6000
0000ef24  mov      w27, wzr
0000ef28  adrp     x26, #0x161000
0000ef2c  add      x19, x19, #0xac6
0000ef30  add      x20, x20, #0x202
0000ef34  add      x21, x21, #0xfb4
0000ef38  add      x22, x22, #0x324
0000ef3c  mov      w4, wzr
0000ef40  str      wzr, [x26, #0x34c]
0000ef44  mov      w0, w4
0000ef48  bl       #0x1da90
0000ef4c  cbz      x0, #0xefa4
0000ef50  mov      x23, x0
0000ef54  bl       #0x1dab0
0000ef58  bl       #0x1daa0
0000ef5c  cbz      x0, #0xefcc
0000ef60  mov      x24, x0
0000ef64  ldr      w4, [x26, #0x34c]
0000ef68  mov      w0, #3
0000ef6c  mov      x1, x19
0000ef70  mov      x2, x20
0000ef74  mov      x3, x21
0000ef78  mov      x5, x24
0000ef7c  bl       #0x1dac0
0000ef80  mov      x0, x24
0000ef84  mov      x1, x22
0000ef88  bl       #0x1db00
0000ef8c  mov      x25, x0
0000ef90  mov      x0, x24
0000ef94  bl       #0x1dae0
0000ef98  cbnz     x25, #0xf01c
0000ef9c  mov      x0, x23
0000efa0  bl       #0x1dad0
0000efa4  ldr      w8, [x26, #0x34c]
0000efa8  adds     w4, w8, #1
0000efac  b.vs     #0xf03c
0000efb0  cmp      w4, #9
0000efb4  str      w4, [x26, #0x34c]
0000efb8  b.le     #0xef44
0000efbc  add      w27, w27, #1
0000efc0  cmp      w27, #0x16
0000efc4  b.ne     #0xef3c
0000efc8  b        #0xeff8
0000efcc  adrp     x1, #0x7000
0000efd0  adrp     x2, #0x6000
0000efd4  adrp     x3, #0x6000
0000efd8  add      x1, x1, #0xac6
0000efdc  add      x2, x2, #0x8e1
0000efe0  add      x3, x3, #0xfb4
0000efe4  mov      w0, #6
0000efe8  bl       #0x1dac0
0000efec  mov      x0, x23
0000eff0  bl       #0x1dad0
0000eff4  ldr      w4, [x26, #0x34c]
0000eff8  adrp     x1, #0x7000
0000effc  adrp     x2, #0x6000
0000f000  adrp     x3, #0x6000
0000f004  add      x1, x1, #0xac6
0000f008  add      x2, x2, #0x747
0000f00c  add      x3, x3, #0xfb4
0000f010  mov      w0, #6
0000f014  bl       #0x1dac0
0000f018  mov      x23, xzr
0000f01c  mov      x0, x23
0000f020  ldr      x27, [sp, #0x10]
0000f024  ldp      x20, x19, [sp, #0x50]
0000f028  ldp      x22, x21, [sp, #0x40]
0000f02c  ldp      x24, x23, [sp, #0x30]
0000f030  ldp      x26, x25, [sp, #0x20]
0000f034  ldp      x29, x30, [sp], #0x60
0000f038  ret      
0000f03c  bl       #0x1daf0
0000f040  udf      #0
0000f044  udf      #0
0000f048  udf      #0
0000f04c  udf      #0
0000f050  udf      #0
0000f054  udf      #0
0000f058  udf      #0
0000f05c  udf      #0
0000f060  udf      #0
0000f064  udf      #0
0000f068  udf      #0
0000f06c  udf      #0
0000f070  udf      #0
0000f074  udf      #0
0000f078  udf      #0
0000f07c  udf      #0
0000f080  udf      #0
0000f084  udf      #0
0000f088  udf      #0
0000f08c  udf      #0
0000f090  udf      #0
0000f094  udf      #0
0000f098  udf      #0
0000f09c  udf      #0
0000f0a0  udf      #0
0000f0a4  udf      #0
0000f0a8  udf      #0
0000f0ac  udf      #0
0000f0b0  udf      #0
0000f0b4  udf      #0
0000f0b8  udf      #0
0000f0bc  udf      #0
0000f0c0  udf      #0
0000f0c4  udf      #0
0000f0c8  udf      #0
0000f0cc  udf      #0
0000f0d0  udf      #0
0000f0d4  udf      #0
0000f0d8  udf      #0
0000f0dc  udf      #0
0000f0e0  udf      #0
0000f0e4  udf      #0
0000f0e8  udf      #0
0000f0ec  udf      #0
0000f0f0  udf      #0
0000f0f4  udf      #0
0000f0f8  udf      #0
0000f0fc  udf      #0
0000f100  udf      #0
0000f104  udf      #0
0000f108  udf      #0
0000f10c  udf      #0
0000f110  udf      #0
0000f114  udf      #0
0000f118  udf      #0
0000f11c  udf      #0
0000f120  udf      #0
0000f124  udf      #0
0000f128  udf      #0
0000f12c  udf      #0
0000f130  udf      #0
0000f134  udf      #0
0000f138  udf      #0
0000f13c  udf      #0
0000f140  udf      #0
0000f144  udf      #0
0000f148  udf      #0
0000f14c  udf      #0
0000f150  udf      #0
0000f154  udf      #0
0000f158  udf      #0
0000f15c  udf      #0
0000f160  udf      #0
0000f164  udf      #0
0000f168  udf      #0
0000f16c  udf      #0
0000f170  udf      #0
0000f174  udf      #0
0000f178  udf      #0
0000f17c  udf      #0
0000f180  udf      #0
0000f184  udf      #0
0000f188  udf      #0
0000f18c  udf      #0
0000f190  udf      #0
0000f194  udf      #0
0000f198  udf      #0
0000f19c  udf      #0
0000f1a0  udf      #0
0000f1a4  udf      #0
0000f1a8  udf      #0
0000f1ac  udf      #0
0000f1b0  udf      #0
0000f1b4  udf      #0
0000f1b8  udf      #0
0000f1bc  udf      #0
0000f1c0  udf      #0
0000f1c4  udf      #0
0000f1c8  udf      #0
0000f1cc  udf      #0
0000f1d0  udf      #0
0000f1d4  udf      #0
0000f1d8  udf      #0
0000f1dc  udf      #0
0000f1e0  udf      #0
0000f1e4  udf      #0
0000f1e8  udf      #0
0000f1ec  udf      #0
0000f1f0  udf      #0
0000f1f4  udf      #0
0000f1f8  udf      #0
0000f1fc  udf      #0
0000f200  udf      #0
0000f204  udf      #0
0000f208  udf      #0
0000f20c  udf      #0
0000f210  udf      #0
0000f214  udf      #0
0000f218  udf      #0
0000f21c  udf      #0
0000f220  udf      #0
0000f224  udf      #0
0000f228  udf      #0
0000f22c  udf      #0
0000f230  udf      #0
0000f234  udf      #0
0000f238  udf      #0
0000f23c  udf      #0
0000f240  udf      #0
0000f244  udf      #0
0000f248  udf      #0
0000f24c  udf      #0
0000f250  udf      #0
0000f254  udf      #0
0000f258  udf      #0
0000f25c  udf      #0
0000f260  udf      #0
0000f264  udf      #0
0000f268  udf      #0
0000f26c  udf      #0
0000f270  udf      #0
0000f274  udf      #0
0000f278  udf      #0
0000f27c  udf      #0
0000f280  udf      #0
0000f284  udf      #0
0000f288  udf      #0
0000f28c  udf      #0
0000f290  udf      #0
0000f294  udf      #0
0000f298  udf      #0
0000f29c  udf      #0
0000f2a0  udf      #0
0000f2a4  udf      #0
0000f2a8  udf      #0
0000f2ac  udf      #0
0000f2b0  udf      #0
0000f2b4  udf      #0
0000f2b8  udf      #0
0000f2bc  udf      #0
0000f2c0  udf      #0
0000f2c4  udf      #0
0000f2c8  udf      #0
0000f2cc  udf      #0
0000f2d0  udf      #0
0000f2d4  udf      #0
0000f2d8  udf      #0
0000f2dc  udf      #0
0000f2e0  udf      #0
0000f2e4  udf      #0
0000f2e8  udf      #0
0000f2ec  udf      #0
0000f2f0  udf      #0
0000f2f4  udf      #0
0000f2f8  udf      #0
0000f2fc  udf      #0
0000f300  udf      #0
0000f304  udf      #0
0000f308  udf      #0
0000f30c  udf      #0
0000f310  udf      #0
0000f314  udf      #0
0000f318  udf      #0
0000f31c  udf      #0
0000f320  udf      #0
0000f324  udf      #0
0000f328  udf      #0
0000f32c  udf      #0
0000f330  udf      #0
0000f334  udf      #0
0000f338  udf      #0
0000f33c  udf      #0
0000f340  udf      #0
0000f344  udf      #0
0000f348  udf      #0
0000f34c  udf      #0
0000f350  udf      #0
0000f354  udf      #0
0000f358  udf      #0
0000f35c  udf      #0
0000f360  udf      #0
0000f364  udf      #0
0000f368  udf      #0
0000f36c  udf      #0
0000f370  udf      #0
0000f374  udf      #0
0000f378  udf      #0
0000f37c  udf      #0
0000f380  udf      #0
0000f384  udf      #0
0000f388  udf      #0
0000f38c  udf      #0
0000f390  udf      #0
0000f394  udf      #0
0000f398  udf      #0
0000f39c  udf      #0
0000f3a0  udf      #0
0000f3a4  udf      #0
0000f3a8  udf      #0
0000f3ac  udf      #0
0000f3b0  udf      #0
0000f3b4  udf      #0
0000f3b8  udf      #0
0000f3bc  udf      #0
0000f3c0  udf      #0
0000f3c4  udf      #0
0000f3c8  udf      #0
0000f3cc  udf      #0
0000f3d0  udf      #0
0000f3d4  udf      #0
0000f3d8  udf      #0
0000f3dc  udf      #0
0000f3e0  udf      #0
0000f3e4  udf      #0
0000f3e8  udf      #0
0000f3ec  udf      #0
0000f3f0  udf      #0
0000f3f4  udf      #0
0000f3f8  udf      #0
0000f3fc  udf      #0
0000f400  udf      #0
0000f404  udf      #0
0000f408  udf      #0
0000f40c  udf      #0
0000f410  udf      #0
0000f414  udf      #0
0000f418  udf      #0
0000f41c  udf      #0
0000f420  udf      #0
0000f424  udf      #0
0000f428  udf      #0
0000f42c  udf      #0
0000f430  udf      #0
0000f434  udf      #0
0000f438  udf      #0
0000f43c  udf      #0
0000f440  udf      #0
0000f444  udf      #0
0000f448  udf      #0
0000f44c  udf      #0
0000f450  udf      #0
0000f454  udf      #0
0000f458  udf      #0
0000f45c  udf      #0
0000f460  udf      #0
0000f464  udf      #0
0000f468  udf      #0
0000f46c  udf      #0
0000f470  udf      #0
0000f474  udf      #0
0000f478  udf      #0
0000f47c  udf      #0
0000f480  udf      #0
0000f484  udf      #0
0000f488  udf      #0
0000f48c  udf      #0
0000f490  udf      #0
0000f494  udf      #0
0000f498  udf      #0
0000f49c  udf      #0
0000f4a0  udf      #0
0000f4a4  udf      #0
0000f4a8  udf      #0
0000f4ac  udf      #0
0000f4b0  udf      #0
0000f4b4  udf      #0
0000f4b8  udf      #0
0000f4bc  udf      #0
0000f4c0  udf      #0
0000f4c4  udf      #0
0000f4c8  udf      #0
0000f4cc  udf      #0
0000f4d0  udf      #0
0000f4d4  udf      #0
0000f4d8  udf      #0
0000f4dc  udf      #0
0000f4e0  udf      #0
0000f4e4  udf      #0
0000f4e8  udf      #0
0000f4ec  udf      #0
0000f4f0  udf      #0
0000f4f4  udf      #0
0000f4f8  udf      #0
0000f4fc  udf      #0
0000f500  udf      #0
0000f504  udf      #0
0000f508  udf      #0
0000f50c  udf      #0
0000f510  udf      #0
0000f514  udf      #0
0000f518  udf      #0
0000f51c  udf      #0
0000f520  udf      #0
0000f524  udf      #0
0000f528  udf      #0
0000f52c  udf      #0
0000f530  udf      #0
0000f534  udf      #0
0000f538  udf      #0
0000f53c  udf      #0
0000f540  udf      #0
0000f544  udf      #0
0000f548  udf      #0
0000f54c  udf      #0
0000f550  udf      #0
0000f554  udf      #0
0000f558  udf      #0
0000f55c  udf      #0
0000f560  udf      #0
0000f564  udf      #0
0000f568  udf      #0
0000f56c  udf      #0
0000f570  udf      #0
0000f574  udf      #0
0000f578  udf      #0
0000f57c  udf      #0
0000f580  udf      #0
0000f584  udf      #0
0000f588  udf      #0
0000f58c  udf      #0
0000f590  udf      #0
0000f594  udf      #0
0000f598  udf      #0
0000f59c  udf      #0
0000f5a0  udf      #0
0000f5a4  udf      #0
0000f5a8  udf      #0
0000f5ac  udf      #0
0000f5b0  udf      #0
0000f5b4  udf      #0
0000f5b8  udf      #0
0000f5bc  udf      #0
0000f5c0  udf      #0
0000f5c4  udf      #0
0000f5c8  udf      #0
0000f5cc  udf      #0
0000f5d0  udf      #0
0000f5d4  udf      #0
0000f5d8  udf      #0
0000f5dc  udf      #0
0000f5e0  udf      #0
0000f5e4  udf      #0
0000f5e8  udf      #0
0000f5ec  udf      #0
0000f5f0  udf      #0
0000f5f4  udf      #0
0000f5f8  udf      #0
0000f5fc  udf      #0
0000f600  udf      #0
0000f604  udf      #0
0000f608  udf      #0
0000f60c  udf      #0
0000f610  udf      #0
0000f614  udf      #0
0000f618  udf      #0
0000f61c  udf      #0
0000f620  udf      #0
0000f624  udf      #0
0000f628  udf      #0
0000f62c  udf      #0
0000f630  udf      #0
0000f634  udf      #0
0000f638  udf      #0
0000f63c  udf      #0
0000f640  udf      #0
0000f644  udf      #0
0000f648  udf      #0
0000f64c  udf      #0
0000f650  udf      #0
0000f654  udf      #0
0000f658  udf      #0
0000f65c  udf      #0
0000f660  udf      #0
0000f664  udf      #0
0000f668  udf      #0
0000f66c  udf      #0
0000f670  udf      #0
0000f674  udf      #0
0000f678  udf      #0
0000f67c  udf      #0
0000f680  udf      #0
0000f684  udf      #0
0000f688  udf      #0
0000f68c  udf      #0
0000f690  udf      #0
0000f694  udf      #0
0000f698  udf      #0
0000f69c  udf      #0
0000f6a0  udf      #0
0000f6a4  udf      #0
0000f6a8  udf      #0
0000f6ac  udf      #0
0000f6b0  udf      #0
0000f6b4  udf      #0
0000f6b8  udf      #0
0000f6bc  udf      #0
0000f6c0  udf      #0
0000f6c4  udf      #0
0000f6c8  udf      #0
0000f6cc  udf      #0
0000f6d0  udf      #0
0000f6d4  udf      #0
0000f6d8  udf      #0
0000f6dc  udf      #0
0000f6e0  udf      #0
0000f6e4  udf      #0
0000f6e8  udf      #0
0000f6ec  udf      #0
0000f6f0  udf      #0
0000f6f4  udf      #0
0000f6f8  udf      #0
0000f6fc  udf      #0
0000f700  udf      #0
0000f704  udf      #0
0000f708  udf      #0
0000f70c  udf      #0
0000f710  udf      #0
0000f714  udf      #0
0000f718  udf      #0
0000f71c  udf      #0
0000f720  udf      #0
0000f724  udf      #0
0000f728  udf      #0
0000f72c  udf      #0
0000f730  udf      #0
0000f734  udf      #0
0000f738  udf      #0
0000f73c  udf      #0
0000f740  udf      #0
0000f744  udf      #0
0000f748  udf      #0
0000f74c  udf      #0
0000f750  udf      #0
0000f754  udf      #0
0000f758  udf      #0
0000f75c  udf      #0
0000f760  udf      #0
0000f764  udf      #0
0000f768  udf      #0
0000f76c  udf      #0
0000f770  udf      #0
0000f774  udf      #0
0000f778  udf      #0
0000f77c  udf      #0
0000f780  udf      #0
0000f784  udf      #0
0000f788  udf      #0
0000f78c  udf      #0
0000f790  udf      #0
0000f794  udf      #0
0000f798  udf      #0
0000f79c  udf      #0
0000f7a0  udf      #0
0000f7a4  udf      #0
0000f7a8  udf      #0
0000f7ac  udf      #0
0000f7b0  udf      #0
0000f7b4  udf      #0
0000f7b8  udf      #0
0000f7bc  udf      #0
0000f7c0  udf      #0
0000f7c4  udf      #0
0000f7c8  udf      #0
0000f7cc  udf      #0
0000f7d0  udf      #0
0000f7d4  udf      #0
0000f7d8  udf      #0
0000f7dc  udf      #0
0000f7e0  udf      #0
0000f7e4  udf      #0
0000f7e8  udf      #0
0000f7ec  udf      #0
0000f7f0  udf      #0
0000f7f4  udf      #0
0000f7f8  udf      #0
0000f7fc  udf      #0
0000f800  udf      #0
0000f804  udf      #0
0000f808  udf      #0
0000f80c  udf      #0
0000f810  udf      #0
0000f814  udf      #0
0000f818  udf      #0
0000f81c  udf      #0
0000f820  udf      #0
0000f824  udf      #0
0000f828  udf      #0
0000f82c  udf      #0
0000f830  udf      #0
0000f834  udf      #0
0000f838  udf      #0
0000f83c  udf      #0
0000f840  udf      #0
0000f844  udf      #0
0000f848  udf      #0
0000f84c  udf      #0
0000f850  udf      #0
0000f854  udf      #0
0000f858  udf      #0
0000f85c  udf      #0
0000f860  udf      #0
0000f864  udf      #0
0000f868  udf      #0
0000f86c  udf      #0
0000f870  udf      #0
0000f874  udf      #0
0000f878  udf      #0
0000f87c  udf      #0
0000f880  udf      #0
0000f884  udf      #0
0000f888  udf      #0
0000f88c  udf      #0
0000f890  udf      #0
0000f894  udf      #0
0000f898  udf      #0
0000f89c  udf      #0
0000f8a0  udf      #0
0000f8a4  udf      #0
0000f8a8  udf      #0
0000f8ac  udf      #0
0000f8b0  udf      #0
0000f8b4  udf      #0
0000f8b8  udf      #0
0000f8bc  udf      #0
0000f8c0  udf      #0
0000f8c4  udf      #0
0000f8c8  udf      #0
0000f8cc  udf      #0
0000f8d0  udf      #0
0000f8d4  udf      #0
0000f8d8  udf      #0
0000f8dc  udf      #0
0000f8e0  udf      #0
0000f8e4  udf      #0
0000f8e8  udf      #0
0000f8ec  udf      #0
0000f8f0  udf      #0
0000f8f4  udf      #0
0000f8f8  udf      #0
0000f8fc  udf      #0
0000f900  udf      #0
0000f904  udf      #0
0000f908  udf      #0
0000f90c  udf      #0
0000f910  udf      #0
0000f914  udf      #0
0000f918  udf      #0
0000f91c  udf      #0
0000f920  udf      #0
0000f924  udf      #0
0000f928  udf      #0
0000f92c  udf      #0
0000f930  udf      #0
0000f934  udf      #0
0000f938  udf      #0
0000f93c  udf      #0
0000f940  udf      #0
0000f944  udf      #0
0000f948  udf      #0
0000f94c  udf      #0
0000f950  udf      #0
0000f954  udf      #0
0000f958  udf      #0
0000f95c  udf      #0
0000f960  udf      #0
0000f964  udf      #0
0000f968  udf      #0
0000f96c  udf      #0
0000f970  udf      #0
0000f974  udf      #0
0000f978  udf      #0
0000f97c  udf      #0
0000f980  udf      #0
0000f984  udf      #0
0000f988  udf      #0
0000f98c  udf      #0
0000f990  udf      #0
0000f994  udf      #0
0000f998  udf      #0
0000f99c  udf      #0
0000f9a0  udf      #0
0000f9a4  udf      #0
0000f9a8  udf      #0
0000f9ac  udf      #0
0000f9b0  udf      #0
0000f9b4  udf      #0
0000f9b8  udf      #0
0000f9bc  udf      #0
0000f9c0  udf      #0
0000f9c4  udf      #0
0000f9c8  udf      #0
0000f9cc  udf      #0
0000f9d0  udf      #0
0000f9d4  udf      #0
0000f9d8  udf      #0
0000f9dc  udf      #0
0000f9e0  udf      #0
0000f9e4  udf      #0
0000f9e8  udf      #0
0000f9ec  udf      #0
0000f9f0  udf      #0
0000f9f4  udf      #0
0000f9f8  udf      #0
0000f9fc  udf      #0
0000fa00  udf      #0
0000fa04  udf      #0
0000fa08  udf      #0
0000fa0c  udf      #0
0000fa10  udf      #0
0000fa14  udf      #0
0000fa18  udf      #0
0000fa1c  udf      #0
0000fa20  udf      #0
0000fa24  udf      #0
0000fa28  udf      #0
0000fa2c  udf      #0
0000fa30  udf      #0
0000fa34  udf      #0
0000fa38  udf      #0
0000fa3c  udf      #0
0000fa40  udf      #0
0000fa44  udf      #0
0000fa48  udf      #0
0000fa4c  udf      #0
0000fa50  udf      #0
0000fa54  udf      #0
0000fa58  udf      #0
0000fa5c  udf      #0
0000fa60  udf      #0
0000fa64  udf      #0
0000fa68  udf      #0
0000fa6c  udf      #0
0000fa70  udf      #0
0000fa74  udf      #0
0000fa78  udf      #0
0000fa7c  udf      #0
0000fa80  udf      #0
0000fa84  udf      #0
0000fa88  udf      #0
0000fa8c  udf      #0
0000fa90  udf      #0
0000fa94  udf      #0
0000fa98  udf      #0
0000fa9c  udf      #0
0000faa0  udf      #0
0000faa4  udf      #0
0000faa8  udf      #0
0000faac  udf      #0
0000fab0  udf      #0
0000fab4  udf      #0
0000fab8  udf      #0
0000fabc  udf      #0
0000fac0  udf      #0
0000fac4  udf      #0
0000fac8  udf      #0
0000facc  udf      #0
0000fad0  udf      #0
0000fad4  udf      #0
0000fad8  udf      #0
0000fadc  udf      #0
0000fae0  udf      #0
0000fae4  udf      #0
0000fae8  udf      #0
0000faec  udf      #0
0000faf0  udf      #0
0000faf4  udf      #0
0000faf8  udf      #0
0000fafc  udf      #0
0000fb00  udf      #0
0000fb04  udf      #0
0000fb08  udf      #0
0000fb0c  udf      #0
0000fb10  udf      #0
0000fb14  udf      #0
0000fb18  udf      #0
0000fb1c  udf      #0
0000fb20  udf      #0
0000fb24  udf      #0
0000fb28  udf      #0
0000fb2c  udf      #0
0000fb30  udf      #0
0000fb34  udf      #0
0000fb38  udf      #0
0000fb3c  udf      #0
0000fb40  udf      #0
0000fb44  udf      #0
0000fb48  udf      #0
0000fb4c  udf      #0
0000fb50  udf      #0
0000fb54  udf      #0
0000fb58  udf      #0
0000fb5c  udf      #0
0000fb60  udf      #0
0000fb64  udf      #0
0000fb68  udf      #0
0000fb6c  udf      #0
0000fb70  udf      #0
0000fb74  udf      #0
0000fb78  udf      #0
0000fb7c  udf      #0
0000fb80  udf      #0
0000fb84  udf      #0
0000fb88  udf      #0
0000fb8c  udf      #0
0000fb90  udf      #0
0000fb94  udf      #0
0000fb98  udf      #0
0000fb9c  udf      #0
0000fba0  udf      #0
0000fba4  udf      #0
0000fba8  udf      #0
0000fbac  udf      #0
0000fbb0  udf      #0
0000fbb4  udf      #0
0000fbb8  udf      #0
0000fbbc  udf      #0
0000fbc0  udf      #0
0000fbc4  udf      #0
0000fbc8  udf      #0
0000fbcc  udf      #0
0000fbd0  udf      #0
0000fbd4  udf      #0
0000fbd8  udf      #0
0000fbdc  udf      #0
0000fbe0  udf      #0
0000fbe4  udf      #0
0000fbe8  udf      #0
0000fbec  udf      #0
0000fbf0  udf      #0
0000fbf4  udf      #0
0000fbf8  udf      #0
0000fbfc  udf      #0
0000fc00  udf      #0
0000fc04  udf      #0
0000fc08  udf      #0
0000fc0c  udf      #0
0000fc10  udf      #0
0000fc14  udf      #0
0000fc18  udf      #0
0000fc1c  udf      #0
0000fc20  udf      #0
0000fc24  udf      #0
0000fc28  udf      #0
0000fc2c  udf      #0
0000fc30  udf      #0
0000fc34  udf      #0
0000fc38  udf      #0
0000fc3c  udf      #0
0000fc40  udf      #0
0000fc44  udf      #0
0000fc48  udf      #0
0000fc4c  udf      #0
0000fc50  udf      #0
0000fc54  udf      #0
0000fc58  udf      #0
0000fc5c  udf      #0
0000fc60  udf      #0
0000fc64  udf      #0
0000fc68  udf      #0
0000fc6c  udf      #0
0000fc70  udf      #0
0000fc74  udf      #0
0000fc78  udf      #0
0000fc7c  udf      #0
0000fc80  udf      #0
0000fc84  udf      #0
0000fc88  udf      #0
0000fc8c  udf      #0
0000fc90  udf      #0
0000fc94  udf      #0
0000fc98  udf      #0
0000fc9c  udf      #0
0000fca0  udf      #0
0000fca4  udf      #0
0000fca8  udf      #0
0000fcac  udf      #0
0000fcb0  udf      #0
0000fcb4  udf      #0
0000fcb8  udf      #0
0000fcbc  udf      #0
0000fcc0  udf      #0
0000fcc4  udf      #0
0000fcc8  udf      #0
0000fccc  udf      #0
0000fcd0  udf      #0
0000fcd4  udf      #0
0000fcd8  udf      #0
0000fcdc  udf      #0
0000fce0  udf      #0
0000fce4  udf      #0
0000fce8  udf      #0
0000fcec  udf      #0
0000fcf0  udf      #0
0000fcf4  udf      #0
0000fcf8  udf      #0
0000fcfc  udf      #0
0000fd00  udf      #0
0000fd04  udf      #0
0000fd08  udf      #0
0000fd0c  udf      #0
0000fd10  udf      #0
0000fd14  udf      #0
0000fd18  udf      #0
0000fd1c  udf      #0
0000fd20  udf      #0
0000fd24  udf      #0
0000fd28  udf      #0
0000fd2c  udf      #0
0000fd30  udf      #0
0000fd34  udf      #0
0000fd38  udf      #0
0000fd3c  udf      #0
0000fd40  udf      #0
0000fd44  udf      #0
0000fd48  udf      #0
0000fd4c  udf      #0
0000fd50  udf      #0
0000fd54  udf      #0
0000fd58  udf      #0
0000fd5c  udf      #0
0000fd60  udf      #0
0000fd64  udf      #0
0000fd68  udf      #0
0000fd6c  udf      #0
0000fd70  udf      #0
0000fd74  udf      #0
0000fd78  udf      #0
0000fd7c  udf      #0
0000fd80  udf      #0
0000fd84  udf      #0
0000fd88  udf      #0
0000fd8c  udf      #0
0000fd90  udf      #0
0000fd94  udf      #0
0000fd98  udf      #0
0000fd9c  udf      #0
0000fda0  udf      #0
0000fda4  udf      #0
0000fda8  udf      #0
0000fdac  udf      #0
0000fdb0  udf      #0
0000fdb4  udf      #0
0000fdb8  udf      #0
0000fdbc  udf      #0
0000fdc0  udf      #0
0000fdc4  udf      #0
0000fdc8  udf      #0
0000fdcc  udf      #0
0000fdd0  udf      #0
0000fdd4  udf      #0
0000fdd8  udf      #0
0000fddc  udf      #0
0000fde0  udf      #0
0000fde4  udf      #0
0000fde8  udf      #0
0000fdec  udf      #0
0000fdf0  udf      #0
0000fdf4  udf      #0
0000fdf8  udf      #0
0000fdfc  udf      #0
0000fe00  udf      #0
0000fe04  udf      #0
0000fe08  udf      #0
0000fe0c  udf      #0
0000fe10  udf      #0
0000fe14  udf      #0
0000fe18  udf      #0
0000fe1c  udf      #0
0000fe20  udf      #0
0000fe24  udf      #0
0000fe28  udf      #0
0000fe2c  udf      #0
0000fe30  udf      #0
0000fe34  udf      #0
0000fe38  udf      #0
0000fe3c  udf      #0
0000fe40  udf      #0
0000fe44  udf      #0
0000fe48  udf      #0
0000fe4c  udf      #0
0000fe50  udf      #0
0000fe54  udf      #0
0000fe58  udf      #0
0000fe5c  udf      #0
0000fe60  udf      #0
0000fe64  udf      #0
0000fe68  udf      #0
0000fe6c  udf      #0
0000fe70  udf      #0
0000fe74  udf      #0
0000fe78  udf      #0
0000fe7c  udf      #0
0000fe80  udf      #0
0000fe84  udf      #0
0000fe88  udf      #0
0000fe8c  udf      #0
0000fe90  udf      #0
0000fe94  udf      #0
0000fe98  udf      #0
0000fe9c  udf      #0
0000fea0  udf      #0
0000fea4  udf      #0
0000fea8  udf      #0
0000feac  udf      #0
0000feb0  udf      #0
0000feb4  udf      #0
0000feb8  udf      #0
0000febc  udf      #0
0000fec0  udf      #0
0000fec4  udf      #0
0000fec8  udf      #0
0000fecc  udf      #0
0000fed0  udf      #0
0000fed4  udf      #0
0000fed8  udf      #0
0000fedc  udf      #0
0000fee0  udf      #0
0000fee4  udf      #0
0000fee8  udf      #0
0000feec  udf      #0
0000fef0  udf      #0
0000fef4  udf      #0
0000fef8  udf      #0
0000fefc  udf      #0
0000ff00  udf      #0
0000ff04  udf      #0
0000ff08  udf      #0
0000ff0c  udf      #0
0000ff10  udf      #0
0000ff14  udf      #0
0000ff18  udf      #0
0000ff1c  udf      #0
0000ff20  udf      #0
0000ff24  udf      #0
0000ff28  udf      #0
0000ff2c  udf      #0
0000ff30  udf      #0
0000ff34  udf      #0
0000ff38  udf      #0
0000ff3c  udf      #0
0000ff40  udf      #0
0000ff44  udf      #0
0000ff48  udf      #0
0000ff4c  udf      #0
0000ff50  udf      #0
0000ff54  udf      #0
0000ff58  udf      #0
0000ff5c  udf      #0
0000ff60  udf      #0
0000ff64  udf      #0
0000ff68  udf      #0
0000ff6c  udf      #0
0000ff70  udf      #0
0000ff74  udf      #0
0000ff78  udf      #0
0000ff7c  udf      #0
0000ff80  udf      #0
0000ff84  udf      #0
0000ff88  udf      #0
0000ff8c  udf      #0
0000ff90  udf      #0
0000ff94  udf      #0
0000ff98  udf      #0
0000ff9c  udf      #0
0000ffa0  udf      #0
0000ffa4  udf      #0
0000ffa8  udf      #0
0000ffac  udf      #0
0000ffb0  udf      #0
0000ffb4  udf      #0
0000ffb8  udf      #0
0000ffbc  udf      #0
0000ffc0  udf      #0
0000ffc4  udf      #0
0000ffc8  udf      #0
0000ffcc  udf      #0
0000ffd0  udf      #0
0000ffd4  udf      #0
0000ffd8  udf      #0
0000ffdc  udf      #0
0000ffe0  udf      #0
0000ffe4  udf      #0
0000ffe8  udf      #0
0000ffec  udf      #0
0000fff0  udf      #0
0000fff4  udf      #0
0000fff8  udf      #0
0000fffc  udf      #0
00010000  mov      x8, #0x356a
00010004  movk     x8, #0x4e3c, lsl #16
00010008  movk     x8, #0xb38d, lsl #32
0001000c  movk     x8, #0xa6d, lsl #48
00010010  cmp      x0, x8
00010014  b.gt     #0x100cc
00010018  mov      x8, #0x4397
0001001c  movk     x8, #0x75f4, lsl #16
00010020  movk     x8, #0x7b4d, lsl #32
00010024  movk     x8, #0xd620, lsl #48
00010028  cmp      x0, x8
0001002c  b.gt     #0x10180
00010030  mov      x8, #0xd5be
00010034  movk     x8, #0xbcac, lsl #16
00010038  movk     x8, #0xf071, lsl #32
0001003c  movk     x8, #0xa76f, lsl #48
00010040  cmp      x0, x8
00010044  b.gt     #0x102b8
00010048  mov      x8, #0xde18
0001004c  movk     x8, #0x2562, lsl #16
00010050  movk     x8, #0xf906, lsl #32
00010054  movk     x8, #0x988f, lsl #48
00010058  cmp      x0, x8
0001005c  b.le     #0x104d8
00010060  mov      x8, #0x17cf
00010064  movk     x8, #0x9e32, lsl #16
00010068  movk     x8, #0xa80b, lsl #32
0001006c  movk     x8, #0x9be7, lsl #48
00010070  cmp      x0, x8
00010074  b.le     #0x10788
00010078  mov      x8, #0x17d0
0001007c  movk     x8, #0x9e32, lsl #16
00010080  movk     x8, #0xa80b, lsl #32
00010084  movk     x8, #0x9be7, lsl #48
00010088  cmp      x0, x8
0001008c  b.eq     #0x10b68
00010090  mov      x8, #0x3d8c
00010094  movk     x8, #0x5e78, lsl #16
00010098  movk     x8, #0xf6c6, lsl #32
0001009c  movk     x8, #0x9c2f, lsl #48
000100a0  cmp      x0, x8
000100a4  b.eq     #0x10b74
000100a8  mov      x8, #0xb576
000100ac  movk     x8, #0x2e07, lsl #16
000100b0  movk     x8, #0x1bbf, lsl #32
000100b4  movk     x8, #0xa58d, lsl #48
000100b8  cmp      x0, x8
000100bc  b.ne     #0x10c6c
000100c0  nop      
000100c4  adr      x8, #0x1ce90
000100c8  b        #0x10d8c
000100cc  mov      x8, #0x79f2
000100d0  movk     x8, #0x1567, lsl #16
000100d4  movk     x8, #0xc984, lsl #32
000100d8  movk     x8, #0x4739, lsl #48
000100dc  cmp      x0, x8
000100e0  b.gt     #0x1021c
000100e4  mov      x8, #0x7cf6
000100e8  movk     x8, #0x538a, lsl #16
000100ec  movk     x8, #0xeec6, lsl #32
000100f0  movk     x8, #0x3011, lsl #48
000100f4  cmp      x0, x8
000100f8  b.gt     #0x1033c
000100fc  mov      x8, #0xc3b1
00010100  movk     x8, #0xc04a, lsl #16
00010104  movk     x8, #0xfb94, lsl #32
00010108  movk     x8, #0x1499, lsl #48
0001010c  cmp      x0, x8
00010110  b.le     #0x1053c
00010114  mov      x8, #0x3d59
00010118  movk     x8, #0x98fd, lsl #16
0001011c  movk     x8, #0x9e97, lsl #32
00010120  movk     x8, #0x1881, lsl #48
00010124  cmp      x0, x8
00010128  b.le     #0x107c4
0001012c  mov      x8, #0x3d5a
00010130  movk     x8, #0x98fd, lsl #16
00010134  movk     x8, #0x9e97, lsl #32
00010138  movk     x8, #0x1881, lsl #48
0001013c  cmp      x0, x8
00010140  b.eq     #0x10b80
00010144  mov      x8, #0x4f4
00010148  movk     x8, #0xfa4d, lsl #16
0001014c  movk     x8, #0x4bb6, lsl #32
00010150  movk     x8, #0x24ce, lsl #48
00010154  cmp      x0, x8
00010158  b.eq     #0x10b8c
0001015c  mov      x8, #0x38d4
00010160  movk     x8, #0x3179, lsl #16
00010164  movk     x8, #0x5cc9, lsl #32
00010168  movk     x8, #0x24d2, lsl #48
0001016c  cmp      x0, x8
00010170  b.ne     #0x10c6c
00010174  nop      
00010178  adr      x8, #0x1cd60
0001017c  b        #0x10d64
00010180  mov      x8, #0xb485
00010184  movk     x8, #0x4717, lsl #16
00010188  movk     x8, #0x1def, lsl #32
0001018c  movk     x8, #0xfb7f, lsl #48
00010190  cmp      x0, x8
00010194  b.gt     #0x103c0
00010198  mov      x8, #0xf29f
0001019c  movk     x8, #0xcd1f, lsl #16
000101a0  movk     x8, #0xb8cf, lsl #32
000101a4  movk     x8, #0xe471, lsl #48
000101a8  cmp      x0, x8
000101ac  b.le     #0x10590
000101b0  mov      x8, #0xc867
000101b4  movk     x8, #0x2969, lsl #16
000101b8  movk     x8, #0x60df, lsl #32
000101bc  movk     x8, #0xeddf, lsl #48
000101c0  cmp      x0, x8
000101c4  b.le     #0x10800
000101c8  mov      x8, #0xc868
000101cc  movk     x8, #0x2969, lsl #16
000101d0  movk     x8, #0x60df, lsl #32
000101d4  movk     x8, #0xeddf, lsl #48
000101d8  cmp      x0, x8
000101dc  b.eq     #0x10ba8
000101e0  mov      x8, #0xf3cf
000101e4  movk     x8, #0x9be0, lsl #16
000101e8  movk     x8, #0x6c14, lsl #32
000101ec  movk     x8, #0xf10e, lsl #48
000101f0  cmp      x0, x8
000101f4  b.eq     #0x10bb4
000101f8  mov      x8, #0x3c88
000101fc  movk     x8, #0xc627, lsl #16
00010200  movk     x8, #0xa5f5, lsl #32
00010204  movk     x8, #0xf50b, lsl #48
00010208  cmp      x0, x8
0001020c  b.ne     #0x10c6c
00010210  nop      
00010214  adr      x8, #0x1cee0
00010218  b        #0x10d8c
0001021c  mov      x8, #0x887
00010220  movk     x8, #0xea95, lsl #16
00010224  movk     x8, #0x7344, lsl #32
00010228  movk     x8, #0x63a8, lsl #48
0001022c  cmp      x0, x8
00010230  b.gt     #0x10444
00010234  mov      x8, #0x44e
00010238  movk     x8, #0xe5bd, lsl #16
0001023c  movk     x8, #0x8617, lsl #32
00010240  movk     x8, #0x58d7, lsl #48
00010244  cmp      x0, x8
00010248  b.le     #0x105e4
0001024c  mov      x8, #0xd0f2
00010250  movk     x8, #0xf694, lsl #16
00010254  movk     x8, #0xf7e6, lsl #32
00010258  movk     x8, #0x5c32, lsl #48
0001025c  cmp      x0, x8
00010260  b.le     #0x1083c
00010264  mov      x8, #0xd0f3
00010268  movk     x8, #0xf694, lsl #16
0001026c  movk     x8, #0xf7e6, lsl #32
00010270  movk     x8, #0x5c32, lsl #48
00010274  cmp      x0, x8
00010278  b.eq     #0x10bc0
0001027c  mov      x8, #0x4bd0
00010280  movk     x8, #0x88bf, lsl #16
00010284  movk     x8, #0xc1b4, lsl #32
00010288  movk     x8, #0x5cc2, lsl #48
0001028c  cmp      x0, x8
00010290  b.eq     #0x10bcc
00010294  mov      x8, #0xacab
00010298  movk     x8, #0xd60d, lsl #16
0001029c  movk     x8, #0x5176, lsl #32
000102a0  movk     x8, #0x605e, lsl #48
000102a4  cmp      x0, x8
000102a8  b.ne     #0x10c6c
000102ac  nop      
000102b0  adr      x8, #0x1cf40
000102b4  b        #0x10d64
000102b8  mov      x8, #0x8bf9
000102bc  movk     x8, #0xdf58, lsl #16
000102c0  movk     x8, #0xda6c, lsl #32
000102c4  movk     x8, #0xbfab, lsl #48
000102c8  cmp      x0, x8
000102cc  b.le     #0x10638
000102d0  mov      x8, #0xef
000102d4  movk     x8, #0xaeef, lsl #16
000102d8  movk     x8, #0x69d1, lsl #32
000102dc  movk     x8, #0xc4af, lsl #48
000102e0  cmp      x0, x8
000102e4  b.le     #0x10878
000102e8  mov      x8, #0xf0
000102ec  movk     x8, #0xaeef, lsl #16
000102f0  movk     x8, #0x69d1, lsl #32
000102f4  movk     x8, #0xc4af, lsl #48
000102f8  cmp      x0, x8
000102fc  b.eq     #0x10bd8
00010300  mov      x8, #0xa64d
00010304  movk     x8, #0xcc25, lsl #16
00010308  movk     x8, #0x4033, lsl #32
0001030c  movk     x8, #0xcee6, lsl #48
00010310  cmp      x0, x8
00010314  b.eq     #0x10bf4
00010318  mov      x8, #0x34ea
0001031c  movk     x8, #0x8de0, lsl #16
00010320  movk     x8, #0xb757, lsl #32
00010324  movk     x8, #0xcf5e, lsl #48
00010328  cmp      x0, x8
0001032c  b.ne     #0x10c6c
00010330  nop      
00010334  adr      x8, #0x1d210
00010338  b        #0x10d24
0001033c  mov      x8, #0x1ac
00010340  movk     x8, #0x47d8, lsl #16
00010344  movk     x8, #0xb6aa, lsl #32
00010348  movk     x8, #0x3afd, lsl #48
0001034c  cmp      x0, x8
00010350  b.le     #0x1068c
00010354  mov      x8, #0x4d75
00010358  movk     x8, #0xde82, lsl #16
0001035c  movk     x8, #0x1be4, lsl #32
00010360  movk     x8, #0x3f4d, lsl #48
00010364  cmp      x0, x8
00010368  b.le     #0x108b4
0001036c  mov      x8, #0x4d76
00010370  movk     x8, #0xde82, lsl #16
00010374  movk     x8, #0x1be4, lsl #32
00010378  movk     x8, #0x3f4d, lsl #48
0001037c  cmp      x0, x8
00010380  b.eq     #0x10c00
00010384  mov      x8, #0x112c
00010388  movk     x8, #0xa7c6, lsl #16
0001038c  movk     x8, #0x3581, lsl #32
00010390  movk     x8, #0x440d, lsl #48
00010394  cmp      x0, x8
00010398  b.eq     #0x10c0c
0001039c  mov      x8, #0x2a07
000103a0  movk     x8, #0x22a6, lsl #16
000103a4  movk     x8, #0x836f, lsl #32
000103a8  movk     x8, #0x4606, lsl #48
000103ac  cmp      x0, x8
000103b0  b.ne     #0x10c6c
000103b4  nop      
000103b8  adr      x8, #0x1cfb0
000103bc  b        #0x10d8c
000103c0  mov      x8, #0xf0a9
000103c4  movk     x8, #0x5883, lsl #16
000103c8  movk     x8, #0x6d0e, lsl #32
000103cc  movk     x8, #0x485, lsl #48
000103d0  cmp      x0, x8
000103d4  b.le     #0x106e0
000103d8  mov      x8, #0x11fd
000103dc  movk     x8, #0x8039, lsl #16
000103e0  movk     x8, #0x16d3, lsl #32
000103e4  movk     x8, #0x6d3, lsl #48
000103e8  cmp      x0, x8
000103ec  b.le     #0x108f0
000103f0  mov      x8, #0x11fe
000103f4  movk     x8, #0x8039, lsl #16
000103f8  movk     x8, #0x16d3, lsl #32
000103fc  movk     x8, #0x6d3, lsl #48
00010400  cmp      x0, x8
00010404  b.eq     #0x10c18
00010408  mov      x8, #0x787
0001040c  movk     x8, #0x2441, lsl #16
00010410  movk     x8, #0x58d3, lsl #32
00010414  movk     x8, #0x759, lsl #48
00010418  cmp      x0, x8
0001041c  b.eq     #0x10c24
00010420  mov      x8, #0x74e1
00010424  movk     x8, #0xddc, lsl #16
00010428  movk     x8, #0x7a49, lsl #32
0001042c  movk     x8, #0x921, lsl #48
00010430  cmp      x0, x8
00010434  b.ne     #0x10c6c
00010438  nop      
0001043c  adr      x8, #0x1cea0
00010440  b        #0x10d8c
00010444  mov      x8, #0xf2c
00010448  movk     x8, #0xb24, lsl #16
0001044c  movk     x8, #0xd6d6, lsl #32
00010450  movk     x8, #0x71ab, lsl #48
00010454  cmp      x0, x8
00010458  b.le     #0x10734
0001045c  mov      x8, #0x7aa4
00010460  movk     x8, #0x37e5, lsl #16
00010464  movk     x8, #0xcb8, lsl #32
00010468  movk     x8, #0x77c3, lsl #48
0001046c  cmp      x0, x8
00010470  b.le     #0x1092c
00010474  mov      x8, #0x7aa5
00010478  movk     x8, #0x37e5, lsl #16
0001047c  movk     x8, #0xcb8, lsl #32
00010480  movk     x8, #0x77c3, lsl #48
00010484  cmp      x0, x8
00010488  b.eq     #0x10c30
0001048c  mov      x8, #0xe939
00010490  movk     x8, #0xdf74, lsl #16
00010494  movk     x8, #0x2eed, lsl #32
00010498  movk     x8, #0x7b3f, lsl #48
0001049c  cmp      x0, x8
000104a0  b.eq     #0x10c3c
000104a4  mov      x8, #0xbcd5
000104a8  movk     x8, #0x7ad8, lsl #16
000104ac  movk     x8, #0xa0fb, lsl #32
000104b0  movk     x8, #0x7e04, lsl #48
000104b4  cmp      x0, x8
000104b8  b.ne     #0x10c6c
000104bc  nop      
000104c0  adr      x8, #0x1d150
000104c4  sub      x8, x1, x8
000104c8  ror      x8, x8, #2
000104cc  cmp      x8, #0xd
000104d0  b.lo     #0x10d94
000104d4  b        #0x10c6c
000104d8  mov      x8, #0x7282
000104dc  movk     x8, #0x7dae, lsl #16
000104e0  movk     x8, #0xf09f, lsl #32
000104e4  movk     x8, #0x8b29, lsl #48
000104e8  cmp      x0, x8
000104ec  b.gt     #0x10978
000104f0  mov      x8, #0xad9d
000104f4  movk     x8, #0x8925, lsl #16
000104f8  movk     x8, #0x9e49, lsl #32
000104fc  movk     x8, #0x8445, lsl #48
00010500  cmp      x0, x8
00010504  b.eq     #0x10c48
00010508  mov      x8, #0x6b05
0001050c  movk     x8, #0x2162, lsl #16
00010510  movk     x8, #0x11eb, lsl #32
00010514  movk     x8, #0x86b9, lsl #48
00010518  cmp      x0, x8
0001051c  b.ne     #0x10c6c
00010520  nop      
00010524  adr      x8, #0x1d2b0
00010528  sub      x8, x1, x8
0001052c  ror      x8, x8, #2
00010530  cmp      x8, #0x22
00010534  b.lo     #0x10d94
00010538  b        #0x10c6c
0001053c  mov      x8, #0x7268
00010540  movk     x8, #0x927b, lsl #16
00010544  movk     x8, #0x88a4, lsl #32
00010548  movk     x8, #0x1400, lsl #48
0001054c  cmp      x0, x8
00010550  b.gt     #0x109b4
00010554  mov      x8, #0x356b
00010558  movk     x8, #0x4e3c, lsl #16
0001055c  movk     x8, #0xb38d, lsl #32
00010560  movk     x8, #0xa6d, lsl #48
00010564  cmp      x0, x8
00010568  b.eq     #0x10c54
0001056c  mov      x8, #0xf4f
00010570  movk     x8, #0x74a5, lsl #16
00010574  movk     x8, #0xdc06, lsl #32
00010578  movk     x8, #0x10e4, lsl #48
0001057c  cmp      x0, x8
00010580  b.ne     #0x10c6c
00010584  nop      
00010588  adr      x8, #0x1d280
0001058c  b        #0x10d8c
00010590  mov      x8, #0x89f8
00010594  movk     x8, #0xd8ce, lsl #16
00010598  movk     x8, #0xdaf6, lsl #32
0001059c  movk     x8, #0xe16b, lsl #48
000105a0  cmp      x0, x8
000105a4  b.gt     #0x109f0
000105a8  mov      x8, #0x4398
000105ac  movk     x8, #0x75f4, lsl #16
000105b0  movk     x8, #0x7b4d, lsl #32
000105b4  movk     x8, #0xd620, lsl #48
000105b8  cmp      x0, x8
000105bc  b.eq     #0x10c74
000105c0  mov      x8, #0x17
000105c4  movk     x8, #0x5bc7, lsl #16
000105c8  movk     x8, #0xc291, lsl #32
000105cc  movk     x8, #0xdaf4, lsl #48
000105d0  cmp      x0, x8
000105d4  b.ne     #0x10c6c
000105d8  nop      
000105dc  adr      x8, #0x1d130
000105e0  b        #0x10d8c
000105e4  mov      x8, #0xccda
000105e8  movk     x8, #0xc6e5, lsl #16
000105ec  movk     x8, #0x9e28, lsl #32
000105f0  movk     x8, #0x4933, lsl #48
000105f4  cmp      x0, x8
000105f8  b.gt     #0x10a2c
000105fc  mov      x8, #0x79f3
00010600  movk     x8, #0x1567, lsl #16
00010604  movk     x8, #0xc984, lsl #32
00010608  movk     x8, #0x4739, lsl #48
0001060c  cmp      x0, x8
00010610  b.eq     #0x10c80
00010614  mov      x8, #0x3a42
00010618  movk     x8, #0x8534, lsl #16
0001061c  movk     x8, #0x15a, lsl #32
00010620  movk     x8, #0x47ce, lsl #48
00010624  cmp      x0, x8
00010628  b.ne     #0x10c6c
0001062c  nop      
00010630  adr      x8, #0x1d0c0
00010634  b        #0x10be0
00010638  mov      x8, #0x9506
0001063c  movk     x8, #0x51a8, lsl #16
00010640  movk     x8, #0x9298, lsl #32
00010644  movk     x8, #0xaf76, lsl #48
00010648  cmp      x0, x8
0001064c  b.gt     #0x10a68
00010650  mov      x8, #0xd5bf
00010654  movk     x8, #0xbcac, lsl #16
00010658  movk     x8, #0xf071, lsl #32
0001065c  movk     x8, #0xa76f, lsl #48
00010660  cmp      x0, x8
00010664  b.eq     #0x10c8c
00010668  mov      x8, #0xba7b
0001066c  movk     x8, #0x460e, lsl #16
00010670  movk     x8, #0xc050, lsl #32
00010674  movk     x8, #0xaecf, lsl #48
00010678  cmp      x0, x8
0001067c  b.ne     #0x10c6c
00010680  nop      
00010684  adr      x8, #0x1ce00
00010688  b        #0x10d64
0001068c  mov      x8, #0xec63
00010690  movk     x8, #0x1c33, lsl #16
00010694  movk     x8, #0x2f8d, lsl #32
00010698  movk     x8, #0x317c, lsl #48
0001069c  cmp      x0, x8
000106a0  b.gt     #0x10aa4
000106a4  mov      x8, #0x7cf7
000106a8  movk     x8, #0x538a, lsl #16
000106ac  movk     x8, #0xeec6, lsl #32
000106b0  movk     x8, #0x3011, lsl #48
000106b4  cmp      x0, x8
000106b8  b.eq     #0x10c98
000106bc  mov      x8, #0x1648
000106c0  movk     x8, #0x7a01, lsl #16
000106c4  movk     x8, #0x1469, lsl #32
000106c8  movk     x8, #0x3017, lsl #48
000106cc  cmp      x0, x8
000106d0  b.ne     #0x10c6c
000106d4  nop      
000106d8  adr      x8, #0x1cdd0
000106dc  b        #0x10d8c
000106e0  mov      x8, #0x513e
000106e4  movk     x8, #0xae, lsl #16
000106e8  movk     x8, #0x81a4, lsl #32
000106ec  movk     x8, #0x7e, lsl #48
000106f0  cmp      x0, x8
000106f4  b.gt     #0x10ae0
000106f8  mov      x8, #0xb486
000106fc  movk     x8, #0x4717, lsl #16
00010700  movk     x8, #0x1def, lsl #32
00010704  movk     x8, #0xfb7f, lsl #48
00010708  cmp      x0, x8
0001070c  b.eq     #0x10ca4
00010710  mov      x8, #0xc3e4
00010714  movk     x8, #0x7a1a, lsl #16
00010718  movk     x8, #0x15f2, lsl #32
0001071c  movk     x8, #0xfb96, lsl #48
00010720  cmp      x0, x8
00010724  b.ne     #0x10c6c
00010728  nop      
0001072c  adr      x8, #0x1cd30
00010730  b        #0x10d8c
00010734  mov      x8, #0xdfd4
00010738  movk     x8, #0x8911, lsl #16
0001073c  movk     x8, #0x8e44, lsl #32
00010740  movk     x8, #0x6cf5, lsl #48
00010744  cmp      x0, x8
00010748  b.gt     #0x10b2c
0001074c  mov      x8, #0x888
00010750  movk     x8, #0xea95, lsl #16
00010754  movk     x8, #0x7344, lsl #32
00010758  movk     x8, #0x63a8, lsl #48
0001075c  cmp      x0, x8
00010760  b.eq     #0x10cb0
00010764  mov      x8, #0xb062
00010768  movk     x8, #0x3a7, lsl #16
0001076c  movk     x8, #0xcdc7, lsl #32
00010770  movk     x8, #0x6a9f, lsl #48
00010774  cmp      x0, x8
00010778  b.ne     #0x10c6c
0001077c  nop      
00010780  adr      x8, #0x1d220
00010784  b        #0x10d8c
00010788  mov      x8, #0xde19
0001078c  movk     x8, #0x2562, lsl #16
00010790  movk     x8, #0xf906, lsl #32
00010794  movk     x8, #0x988f, lsl #48
00010798  cmp      x0, x8
0001079c  b.eq     #0x10cbc
000107a0  mov      x8, #0x195a
000107a4  movk     x8, #0x4bd, lsl #16
000107a8  movk     x8, #0xbc3d, lsl #32
000107ac  movk     x8, #0x99f1, lsl #48
000107b0  cmp      x0, x8
000107b4  b.ne     #0x10c6c
000107b8  nop      
000107bc  adr      x8, #0x1cd50
000107c0  b        #0x10d8c
000107c4  mov      x8, #0xc3b2
000107c8  movk     x8, #0xc04a, lsl #16
000107cc  movk     x8, #0xfb94, lsl #32
000107d0  movk     x8, #0x1499, lsl #48
000107d4  cmp      x0, x8
000107d8  b.eq     #0x10cc8
000107dc  mov      x8, #0x7003
000107e0  movk     x8, #0x9713, lsl #16
000107e4  movk     x8, #0x1f8b, lsl #32
000107e8  movk     x8, #0x167d, lsl #48
000107ec  cmp      x0, x8
000107f0  b.ne     #0x10c6c
000107f4  nop      
000107f8  adr      x8, #0x1cdc0
000107fc  b        #0x10d8c
00010800  mov      x8, #0xf2a0
00010804  movk     x8, #0xcd1f, lsl #16
00010808  movk     x8, #0xb8cf, lsl #32
0001080c  movk     x8, #0xe471, lsl #48
00010810  cmp      x0, x8
00010814  b.eq     #0x10cd4
00010818  mov      x8, #0x4d73
0001081c  movk     x8, #0xa212, lsl #16
00010820  movk     x8, #0x64c6, lsl #32
00010824  movk     x8, #0xe904, lsl #48
00010828  cmp      x0, x8
0001082c  b.ne     #0x10c6c
00010830  nop      
00010834  adr      x8, #0x1cef0
00010838  b        #0x10d64
0001083c  mov      x8, #0x44f
00010840  movk     x8, #0xe5bd, lsl #16
00010844  movk     x8, #0x8617, lsl #32
00010848  movk     x8, #0x58d7, lsl #48
0001084c  cmp      x0, x8
00010850  b.eq     #0x10ce0
00010854  mov      x8, #0x2fe4
00010858  movk     x8, #0xe6a3, lsl #16
0001085c  movk     x8, #0xb016, lsl #32
00010860  movk     x8, #0x5b6f, lsl #48
00010864  cmp      x0, x8
00010868  b.ne     #0x10c6c
0001086c  nop      
00010870  adr      x8, #0x1d0e0
00010874  b        #0x10d8c
00010878  mov      x8, #0x8bfa
0001087c  movk     x8, #0xdf58, lsl #16
00010880  movk     x8, #0xda6c, lsl #32
00010884  movk     x8, #0xbfab, lsl #48
00010888  cmp      x0, x8
0001088c  b.eq     #0x10cec
00010890  mov      x8, #0x4c08
00010894  movk     x8, #0x6c0, lsl #16
00010898  movk     x8, #0x8961, lsl #32
0001089c  movk     x8, #0xc3f4, lsl #48
000108a0  cmp      x0, x8
000108a4  b.ne     #0x10c6c
000108a8  nop      
000108ac  adr      x8, #0x1cf10
000108b0  b        #0x10d8c
000108b4  mov      x8, #0x1ad
000108b8  movk     x8, #0x47d8, lsl #16
000108bc  movk     x8, #0xb6aa, lsl #32
000108c0  movk     x8, #0x3afd, lsl #48
000108c4  cmp      x0, x8
000108c8  b.eq     #0x10cf8
000108cc  mov      x8, #0x4bf2
000108d0  movk     x8, #0x8ed7, lsl #16
000108d4  movk     x8, #0xcfe3, lsl #32
000108d8  movk     x8, #0x3c3e, lsl #48
000108dc  cmp      x0, x8
000108e0  b.ne     #0x10c6c
000108e4  nop      
000108e8  adr      x8, #0x1ced0
000108ec  b        #0x10d8c
000108f0  mov      x8, #0xf0aa
000108f4  movk     x8, #0x5883, lsl #16
000108f8  movk     x8, #0x6d0e, lsl #32
000108fc  movk     x8, #0x485, lsl #48
00010900  cmp      x0, x8
00010904  b.eq     #0x10d04
00010908  mov      x8, #0xe502
0001090c  movk     x8, #0x6a8e, lsl #16
00010910  movk     x8, #0x2543, lsl #32
00010914  movk     x8, #0x58e, lsl #48
00010918  cmp      x0, x8
0001091c  b.ne     #0x10c6c
00010920  nop      
00010924  adr      x8, #0x1cfc0
00010928  b        #0x10d8c
0001092c  mov      x8, #0xf2d
00010930  movk     x8, #0xb24, lsl #16
00010934  movk     x8, #0xd6d6, lsl #32
00010938  movk     x8, #0x71ab, lsl #48
0001093c  cmp      x0, x8
00010940  b.eq     #0x10d10
00010944  mov      x8, #0x47b1
00010948  movk     x8, #0x574d, lsl #16
0001094c  movk     x8, #0x966c, lsl #32
00010950  movk     x8, #0x741b, lsl #48
00010954  cmp      x0, x8
00010958  b.ne     #0x10c6c
0001095c  nop      
00010960  adr      x8, #0x1cfd0
00010964  sub      x8, x1, x8
00010968  ror      x8, x8, #2
0001096c  cmp      x8, #0x14
00010970  b.lo     #0x10d94
00010974  b        #0x10c6c
00010978  mov      x8, #0x7283
0001097c  movk     x8, #0x7dae, lsl #16
00010980  movk     x8, #0xf09f, lsl #32
00010984  movk     x8, #0x8b29, lsl #48
00010988  cmp      x0, x8
0001098c  b.eq     #0x10d1c
00010990  mov      x8, #0xf540
00010994  movk     x8, #0x683f, lsl #16
00010998  movk     x8, #0x62ae, lsl #32
0001099c  movk     x8, #0x8cb3, lsl #48
000109a0  cmp      x0, x8
000109a4  b.ne     #0x10c6c
000109a8  nop      
000109ac  adr      x8, #0x1cd90
000109b0  b        #0x10d8c
000109b4  mov      x8, #0x7269
000109b8  movk     x8, #0x927b, lsl #16
000109bc  movk     x8, #0x88a4, lsl #32
000109c0  movk     x8, #0x1400, lsl #48
000109c4  cmp      x0, x8
000109c8  b.eq     #0x10d38
000109cc  mov      x8, #0x29c7
000109d0  movk     x8, #0x3a81, lsl #16
000109d4  movk     x8, #0x6c87, lsl #32
000109d8  movk     x8, #0x142b, lsl #48
000109dc  cmp      x0, x8
000109e0  b.ne     #0x10c6c
000109e4  nop      
000109e8  adr      x8, #0x1cf50
000109ec  b        #0x10d24
000109f0  mov      x8, #0x89f9
000109f4  movk     x8, #0xd8ce, lsl #16
000109f8  movk     x8, #0xdaf6, lsl #32
000109fc  movk     x8, #0xe16b, lsl #48
00010a00  cmp      x0, x8
00010a04  b.eq     #0x10d44
00010a08  mov      x8, #0xe639
00010a0c  movk     x8, #0x38cc, lsl #16
00010a10  movk     x8, #0xc5f3, lsl #32
00010a14  movk     x8, #0xe3e9, lsl #48
00010a18  cmp      x0, x8
00010a1c  b.ne     #0x10c6c
00010a20  nop      
00010a24  adr      x8, #0x1d350
00010a28  b        #0x10d64
00010a2c  mov      x8, #0xccdb
00010a30  movk     x8, #0xc6e5, lsl #16
00010a34  movk     x8, #0x9e28, lsl #32
00010a38  movk     x8, #0x4933, lsl #48
00010a3c  cmp      x0, x8
00010a40  b.eq     #0x10d50
00010a44  mov      x8, #0x734e
00010a48  movk     x8, #0xffb2, lsl #16
00010a4c  movk     x8, #0x793e, lsl #32
00010a50  movk     x8, #0x50a9, lsl #48
00010a54  cmp      x0, x8
00010a58  b.ne     #0x10c6c
00010a5c  nop      
00010a60  adr      x8, #0x1cdf0
00010a64  b        #0x10d24
00010a68  mov      x8, #0x9507
00010a6c  movk     x8, #0x51a8, lsl #16
00010a70  movk     x8, #0x9298, lsl #32
00010a74  movk     x8, #0xaf76, lsl #48
00010a78  cmp      x0, x8
00010a7c  b.eq     #0x10d5c
00010a80  mov      x8, #0xfaf4
00010a84  movk     x8, #0x9d51, lsl #16
00010a88  movk     x8, #0xced0, lsl #32
00010a8c  movk     x8, #0xbdb1, lsl #48
00010a90  cmp      x0, x8
00010a94  b.ne     #0x10c6c
00010a98  nop      
00010a9c  adr      x8, #0x1ce60
00010aa0  b        #0x10d8c
00010aa4  mov      x8, #0xec64
00010aa8  movk     x8, #0x1c33, lsl #16
00010aac  movk     x8, #0x2f8d, lsl #32
00010ab0  movk     x8, #0x317c, lsl #48
00010ab4  cmp      x0, x8
00010ab8  b.eq     #0x10d78
00010abc  mov      x8, #0xbf64
00010ac0  movk     x8, #0x30bc, lsl #16
00010ac4  movk     x8, #0x50fc, lsl #32
00010ac8  movk     x8, #0x3316, lsl #48
00010acc  cmp      x0, x8
00010ad0  b.ne     #0x10c6c
00010ad4  nop      
00010ad8  adr      x8, #0x1d290
00010adc  b        #0x10d8c
00010ae0  mov      x8, #0x513f
00010ae4  movk     x8, #0xae, lsl #16
00010ae8  movk     x8, #0x81a4, lsl #32
00010aec  movk     x8, #0x7e, lsl #48
00010af0  cmp      x0, x8
00010af4  b.eq     #0x10d84
00010af8  mov      x8, #0x2445
00010afc  movk     x8, #0x2924, lsl #16
00010b00  movk     x8, #0xa43e, lsl #32
00010b04  movk     x8, #0x2b3, lsl #48
00010b08  cmp      x0, x8
00010b0c  b.ne     #0x10c6c
00010b10  nop      
00010b14  adr      x8, #0x1d020
00010b18  sub      x8, x1, x8
00010b1c  ror      x8, x8, #2
00010b20  cmp      x8, #0x23
00010b24  b.lo     #0x10d94
00010b28  b        #0x10c6c
00010b2c  mov      x8, #0xdfd5
00010b30  movk     x8, #0x8911, lsl #16
00010b34  movk     x8, #0x8e44, lsl #32
00010b38  movk     x8, #0x6cf5, lsl #48
00010b3c  cmp      x0, x8
00010b40  b.eq     #0x10d98
00010b44  mov      x8, #0x2db1
00010b48  movk     x8, #0x8682, lsl #16
00010b4c  movk     x8, #0x4710, lsl #32
00010b50  movk     x8, #0x6f9b, lsl #48
00010b54  cmp      x0, x8
00010b58  b.ne     #0x10c6c
00010b5c  nop      
00010b60  adr      x8, #0x1d0b0
00010b64  b        #0x10d64
00010b68  nop      
00010b6c  adr      x8, #0x1cf80
00010b70  b        #0x10d24
00010b74  nop      
00010b78  adr      x8, #0x1ce40
00010b7c  b        #0x10d64
00010b80  nop      
00010b84  adr      x8, #0x1ce50
00010b88  b        #0x10da0
00010b8c  nop      
00010b90  adr      x8, #0x1d0f0
00010b94  sub      x8, x1, x8
00010b98  ror      x8, x8, #2
00010b9c  cmp      x8, #8
00010ba0  b.lo     #0x10d94
00010ba4  b        #0x10c6c
00010ba8  nop      
00010bac  adr      x8, #0x1cec0
00010bb0  b        #0x10d8c
00010bb4  nop      
00010bb8  adr      x8, #0x1d140
00010bbc  b        #0x10d8c
00010bc0  nop      
00010bc4  adr      x8, #0x1d230
00010bc8  b        #0x10d8c
00010bcc  nop      
00010bd0  adr      x8, #0x1cd10
00010bd4  b        #0x10d8c
00010bd8  nop      
00010bdc  adr      x8, #0x1d110
00010be0  sub      x8, x1, x8
00010be4  ror      x8, x8, #2
00010be8  cmp      x8, #5
00010bec  b.lo     #0x10d94
00010bf0  b        #0x10c6c
00010bf4  nop      
00010bf8  adr      x8, #0x1d340
00010bfc  b        #0x10d8c
00010c00  nop      
00010c04  adr      x8, #0x1cd80
00010c08  b        #0x10d8c
00010c0c  nop      
00010c10  adr      x8, #0x1cd40
00010c14  b        #0x10d8c
00010c18  nop      
00010c1c  adr      x8, #0x1cf20
00010c20  b        #0x10d8c
00010c24  nop      
00010c28  adr      x8, #0x1ce20
00010c2c  b        #0x10d64
00010c30  nop      
00010c34  adr      x8, #0x1cda0
00010c38  b        #0x10d8c
00010c3c  nop      
00010c40  adr      x8, #0x1d190
00010c44  b        #0x10d8c
00010c48  nop      
00010c4c  adr      x8, #0x1cd20
00010c50  b        #0x10d8c
00010c54  nop      
00010c58  adr      x8, #0x1d1a0
00010c5c  sub      x8, x1, x8
00010c60  ror      x8, x8, #2
00010c64  cmp      x8, #0x15
00010c68  b.lo     #0x10d94
00010c6c  mov      x0, x2
00010c70  b        #0xeed0
00010c74  nop      
00010c78  adr      x8, #0x1cd00
00010c7c  b        #0x10d8c
00010c80  nop      
00010c84  adr      x8, #0x1cf90
00010c88  b        #0x10d8c
00010c8c  nop      
00010c90  adr      x8, #0x1ce10
00010c94  b        #0x10d8c
00010c98  nop      
00010c9c  adr      x8, #0x1ce30
00010ca0  b        #0x10d64
00010ca4  nop      
00010ca8  adr      x8, #0x1d260
00010cac  b        #0x10da0
00010cb0  nop      
00010cb4  adr      x8, #0x1cf70
00010cb8  b        #0x10d24
00010cbc  nop      
00010cc0  adr      x8, #0x1d270
00010cc4  b        #0x10d8c
00010cc8  nop      
00010ccc  adr      x8, #0x1d240
00010cd0  b        #0x10d8c
00010cd4  nop      
00010cd8  adr      x8, #0x1ce70
00010cdc  b        #0x10d8c
00010ce0  nop      
00010ce4  adr      x8, #0x1cd70
00010ce8  b        #0x10d8c
00010cec  nop      
00010cf0  adr      x8, #0x1d200
00010cf4  b        #0x10d8c
00010cf8  nop      
00010cfc  adr      x8, #0x1ceb0
00010d00  b        #0x10d8c
00010d04  nop      
00010d08  adr      x8, #0x1cfa0
00010d0c  b        #0x10d8c
00010d10  nop      
00010d14  adr      x8, #0x1cdb0
00010d18  b        #0x10d8c
00010d1c  nop      
00010d20  adr      x8, #0x1cf60
00010d24  sub      x8, x1, x8
00010d28  ror      x8, x8, #2
00010d2c  cmp      x8, #3
00010d30  b.lo     #0x10d94
00010d34  b        #0x10c6c
00010d38  nop      
00010d3c  adr      x8, #0x1ce80
00010d40  b        #0x10d8c
00010d44  nop      
00010d48  adr      x8, #0x1d250
00010d4c  b        #0x10d8c
00010d50  nop      
00010d54  adr      x8, #0x1cf30
00010d58  b        #0x10d64
00010d5c  nop      
00010d60  adr      x8, #0x1cf00
00010d64  sub      x8, x1, x8
00010d68  ror      x8, x8, #2
00010d6c  cmp      x8, #2
00010d70  b.lo     #0x10d94
00010d74  b        #0x10c6c
00010d78  nop      
00010d7c  adr      x8, #0x1cde0
00010d80  b        #0x10d8c
00010d84  nop      
00010d88  adr      x8, #0x1ccf0
00010d8c  cmp      x1, x8
00010d90  b.ne     #0x10c6c
00010d94  ret      
00010d98  nop      
00010d9c  adr      x8, #0x1d2a0
00010da0  sub      x8, x1, x8
00010da4  ror      x8, x8, #2
00010da8  cmp      x8, #4
00010dac  b.lo     #0x10d94
00010db0  b        #0x10c6c
00010db4  stp      x29, x30, [sp, #-0x20]!
00010db8  str      x19, [sp, #0x10]
00010dbc  mov      x29, sp
00010dc0  adrp     x19, #0x1f000
00010dc4  ldr      x19, [x19, #0x3b8]
00010dc8  ldr      x8, [x19]
00010dcc  cbnz     x8, #0x10dd8
00010dd0  bl       #0x1da80
00010dd4  str      x0, [x19]
00010dd8  ldr      x19, [sp, #0x10]
00010ddc  ldp      x29, x30, [sp], #0x20
00010de0  ret      
00010de4  stp      x29, x30, [sp, #-0x20]!
00010de8  str      x19, [sp, #0x10]
00010dec  mov      x29, sp
00010df0  adrp     x19, #0x1f000
00010df4  ldr      x19, [x19, #0x3b8]
00010df8  ldr      x0, [x19]
00010dfc  cbz      x0, #0x10e08
00010e00  bl       #0x1dad0
00010e04  str      xzr, [x19]
00010e08  ldr      x19, [sp, #0x10]
00010e0c  ldp      x29, x30, [sp], #0x20
00010e10  ret      
00010e14  stp      x29, x30, [sp, #-0x20]!
00010e18  str      x19, [sp, #0x10]
00010e1c  mov      x29, sp
00010e20  adrp     x1, #0x6000
00010e24  adrp     x2, #0x6000
00010e28  adrp     x3, #0x7000
00010e2c  add      x1, x1, #0x76e
00010e30  add      x2, x2, #0x450
00010e34  add      x3, x3, #0x4d6
00010e38  mov      w0, #3
00010e3c  bl       #0x1dac0
00010e40  adrp     x19, #0x1f000
00010e44  ldr      x19, [x19, #0x3b8]
00010e48  ldr      x0, [x19]
00010e4c  cbz      x0, #0x10e58
00010e50  bl       #0x1dad0
00010e54  str      xzr, [x19]
00010e58  bl       #0x1da80
00010e5c  mov      x8, x0
00010e60  adrp     x1, #0x6000
00010e64  adrp     x2, #0x5000
00010e68  adrp     x3, #0x7000
00010e6c  add      x1, x1, #0x76e
00010e70  add      x2, x2, #0xfe0
00010e74  str      x8, [x19]
00010e78  ldr      x19, [sp, #0x10]
00010e7c  add      x3, x3, #0x4d6
00010e80  mov      w0, #3
00010e84  ldp      x29, x30, [sp], #0x20
00010e88  b        #0x1dac0
00010e8c  stp      x29, x30, [sp, #-0x50]!
00010e90  str      x25, [sp, #0x10]
00010e94  mov      x29, sp
00010e98  stp      x24, x23, [sp, #0x20]
00010e9c  stp      x22, x21, [sp, #0x30]
00010ea0  stp      x20, x19, [sp, #0x40]
00010ea4  adrp     x24, #0x1f000
00010ea8  mov      w19, w0
00010eac  ldr      x24, [x24, #0x3b8]
00010eb0  ldr      x8, [x24]
00010eb4  cbnz     x8, #0x10ec4
00010eb8  bl       #0x1da80
00010ebc  mov      x8, x0
00010ec0  str      x0, [x24]
00010ec4  adrp     x20, #0x7000
00010ec8  adrp     x21, #0x6000
00010ecc  adrp     x22, #0x6000
00010ed0  adrp     x23, #0x7000
00010ed4  mov      w25, #0x15
00010ed8  add      x20, x20, #0xc0b
00010edc  add      x21, x21, #0x76e
00010ee0  add      x22, x22, #0xc9d
00010ee4  add      x23, x23, #0x923
00010ee8  cbz      x8, #0x10f20
00010eec  mov      x0, x8
00010ef0  mov      x1, x20
00010ef4  bl       #0x1db10
00010ef8  cbz      x0, #0x10f20
00010efc  mov      w1, wzr
00010f00  mov      w2, w19
00010f04  bl       #0x1db20
00010f08  cbz      w0, #0x10f34
00010f0c  mov      w0, #6
00010f10  mov      x1, x21
00010f14  mov      x2, x22
00010f18  mov      x3, x23
00010f1c  bl       #0x1dac0
00010f20  cbz      w25, #0x10f34
00010f24  ldr      x8, [x24]
00010f28  sub      w25, w25, #1
00010f2c  cbnz     x8, #0x10eec
00010f30  b        #0x10f20
00010f34  ldp      x20, x19, [sp, #0x40]
00010f38  ldp      x22, x21, [sp, #0x30]
00010f3c  ldp      x24, x23, [sp, #0x20]
00010f40  ldr      x25, [sp, #0x10]
00010f44  ldp      x29, x30, [sp], #0x50
00010f48  ret      
00010f4c  stp      x29, x30, [sp, #-0x60]!
00010f50  str      x27, [sp, #0x10]
00010f54  mov      x29, sp
00010f58  stp      x26, x25, [sp, #0x20]
00010f5c  stp      x24, x23, [sp, #0x30]
00010f60  stp      x22, x21, [sp, #0x40]
00010f64  stp      x20, x19, [sp, #0x50]
00010f68  adrp     x24, #0x1f000
00010f6c  mov      w19, w1
00010f70  ldr      x24, [x24, #0x3b8]
00010f74  ldr      x8, [x24]
00010f78  cbnz     x8, #0x10f84
00010f7c  bl       #0x1da80
00010f80  str      x0, [x24]
00010f84  adrp     x20, #0x6000
00010f88  adrp     x21, #0x7000
00010f8c  adrp     x22, #0x7000
00010f90  adrp     x23, #0x7000
00010f94  adrp     x26, #0x7000
00010f98  adrp     x27, #0x5000
00010f9c  mov      w25, #0x16
00010fa0  add      x20, x20, #0x76e
00010fa4  add      x21, x21, #0x947
00010fa8  add      x22, x22, #0x13b
00010fac  add      x23, x23, #0x38
00010fb0  add      x26, x26, #0xb6a
00010fb4  add      x27, x27, #0xe90
00010fb8  b        #0x10fd4
00010fbc  mov      x2, x26
00010fc0  mov      w0, #6
00010fc4  mov      x1, x20
00010fc8  bl       #0x1dac0
00010fcc  subs     w25, w25, #1
00010fd0  b.eq     #0x11018
00010fd4  mov      w0, #3
00010fd8  mov      x1, x20
00010fdc  mov      x2, x21
00010fe0  mov      x3, x22
00010fe4  mov      w4, w19
00010fe8  bl       #0x1dac0
00010fec  ldr      x0, [x24]
00010ff0  cbz      x0, #0x10fcc
00010ff4  mov      x1, x23
00010ff8  bl       #0x1db10
00010ffc  cbz      x0, #0x10fbc
00011000  mov      w1, wzr
00011004  mov      w2, w19
00011008  bl       #0x1db20
0001100c  mov      x2, x27
00011010  cbnz     w0, #0x10fc0
00011014  b        #0x1101c
00011018  mov      w0, #-0x26
0001101c  ldp      x20, x19, [sp, #0x50]
00011020  ldp      x22, x21, [sp, #0x40]
00011024  ldp      x24, x23, [sp, #0x30]
00011028  ldp      x26, x25, [sp, #0x20]
0001102c  ldr      x27, [sp, #0x10]
00011030  ldp      x29, x30, [sp], #0x60
00011034  ret      
00011038  stp      x29, x30, [sp, #-0x40]!
0001103c  str      x23, [sp, #0x10]
00011040  mov      x29, sp
00011044  stp      x22, x21, [sp, #0x20]
00011048  stp      x20, x19, [sp, #0x30]
0001104c  mov      w22, w4
00011050  mov      w21, w3
00011054  mov      w19, w2
00011058  mov      w20, w1
0001105c  adrp     x1, #0x6000
00011060  adrp     x2, #0x6000
00011064  adrp     x3, #0x6000
00011068  add      x1, x1, #0x76e
0001106c  add      x2, x2, #0x4ed
00011070  add      x3, x3, #0xeaa
00011074  mov      w0, #3
00011078  mov      w4, w20
0001107c  mov      w5, w19
00011080  mov      w6, w21
00011084  mov      w7, w22
00011088  bl       #0x1dac0
0001108c  cmp      w20, #0x17
00011090  b.lo     #0x110c4
00011094  cmp      w20, #0x64
00011098  b.eq     #0x110c4
0001109c  adrp     x1, #0x6000
000110a0  adrp     x2, #0x5000
000110a4  adrp     x3, #0x6000
000110a8  add      x1, x1, #0x76e
000110ac  add      x2, x2, #0xea6
000110b0  add      x3, x3, #0xeaa
000110b4  mov      w0, #6
000110b8  mov      w4, w20
000110bc  bl       #0x1dac0
000110c0  b        #0x11170
000110c4  adrp     x23, #0x1f000
000110c8  ldr      x23, [x23, #0x3b8]
000110cc  ldr      x8, [x23]
000110d0  cbnz     x8, #0x110e0
000110d4  bl       #0x1da80
000110d8  mov      x8, x0
000110dc  str      x0, [x23]
000110e0  mov      w0, wzr
000110e4  cmp      w20, #0x64
000110e8  b.hi     #0x11174
000110ec  adrp     x10, #0x7000
000110f0  mov      w9, w20
000110f4  add      x10, x10, #0xde4
000110f8  adr      x11, #0x11108
000110fc  ldrb     w12, [x10, x9]
00011100  add      x11, x11, x12, lsl #2
00011104  br       x11
00011108  cbz      x8, #0x1114c
0001110c  adrp     x9, #0x1f000
00011110  mov      x0, x8
00011114  add      x9, x9, #8
00011118  ldr      x20, [x9, w20, uxtw #3]
0001111c  mov      x1, x20
00011120  bl       #0x1db10
00011124  cbz      x0, #0x11154
00011128  mov      w1, wzr
0001112c  mov      w2, w19
00011130  bl       #0x1db20
00011134  cbz      w0, #0x11174
00011138  adrp     x1, #0x6000
0001113c  adrp     x2, #0x6000
00011140  add      x1, x1, #0x76e
00011144  add      x2, x2, #0x13a
00011148  b        #0x11164
0001114c  mov      w0, wzr
00011150  b        #0x11174
00011154  adrp     x1, #0x6000
00011158  adrp     x2, #0x6000
0001115c  add      x1, x1, #0x76e
00011160  add      x2, x2, #0xcb7
00011164  mov      w0, #6
00011168  mov      x3, x20
0001116c  bl       #0x1dac0
00011170  mov      w0, #-0x26
00011174  ldp      x20, x19, [sp, #0x30]
00011178  ldp      x22, x21, [sp, #0x20]
0001117c  ldr      x23, [sp, #0x10]
00011180  ldp      x29, x30, [sp], #0x40
00011184  ret      
00011188  mov      w0, wzr
0001118c  cmp      w19, #1
00011190  b.ne     #0x11174
00011194  cmp      w21, #1
00011198  b.ne     #0x11174
0001119c  adrp     x8, #0x1f000
000111a0  mov      w9, #1
000111a4  mov      w0, wzr
000111a8  ldr      x8, [x8, #0x3c0]
000111ac  strb     w9, [x8]
000111b0  b        #0x11174
000111b4  mov      w0, wzr
000111b8  cmp      w19, #0x64
000111bc  b.ne     #0x11174
000111c0  cmp      w21, #0x64
000111c4  b.ne     #0x11174
000111c8  cmp      w22, #0x64
000111cc  b.ne     #0x11174
000111d0  bl       #0x1db30
000111d4  mov      w0, wzr
000111d8  b        #0x11174
000111dc  adrp     x8, #0x1f000
000111e0  mov      w9, #1
000111e4  mov      w0, wzr
000111e8  ldr      x8, [x8, #0x3d0]
000111ec  str      w9, [x8, #0x28]
000111f0  b        #0x11174
000111f4  stp      x29, x30, [sp, #-0x40]!
000111f8  stp      x24, x23, [sp, #0x10]
000111fc  mov      x29, sp
00011200  stp      x22, x21, [sp, #0x20]
00011204  stp      x20, x19, [sp, #0x30]
00011208  adrp     x23, #0x1f000
0001120c  ldr      x23, [x23, #0x3b8]
00011210  ldr      x0, [x23]
00011214  cbnz     x0, #0x11220
00011218  bl       #0x1da80
0001121c  str      x0, [x23]
00011220  adrp     x19, #0x7000
00011224  adrp     x20, #0x6000
00011228  adrp     x21, #0x7000
0001122c  adrp     x22, #0x6000
00011230  mov      w24, #0x15
00011234  add      x19, x19, #0x5b6
00011238  add      x20, x20, #0x76e
0001123c  add      x21, x21, #0xc54
00011240  add      x22, x22, #0x14c
00011244  cbz      x0, #0x11278
00011248  mov      x1, x19
0001124c  bl       #0x1db10
00011250  cbz      x0, #0x11278
00011254  mov      w1, wzr
00011258  mov      w2, #1
0001125c  bl       #0x1db20
00011260  cbz      w0, #0x1128c
00011264  mov      w0, #6
00011268  mov      x1, x20
0001126c  mov      x2, x21
00011270  mov      x3, x22
00011274  bl       #0x1dac0
00011278  cbz      w24, #0x1128c
0001127c  ldr      x0, [x23]
00011280  sub      w24, w24, #1
00011284  cbnz     x0, #0x11248
00011288  b        #0x11278
0001128c  ldp      x20, x19, [sp, #0x30]
00011290  ldp      x22, x21, [sp, #0x20]
00011294  ldp      x24, x23, [sp, #0x10]
00011298  ldp      x29, x30, [sp], #0x40
0001129c  ret      
000112a0  stp      x29, x30, [sp, #-0x30]!
000112a4  stp      x22, x21, [sp, #0x10]
000112a8  mov      x29, sp
000112ac  stp      x20, x19, [sp, #0x20]
000112b0  adrp     x22, #0x1f000
000112b4  mov      x20, x3
000112b8  mov      x19, x2
000112bc  mov      w21, w1
000112c0  ldr      x22, [x22, #0x3b8]
000112c4  str      wzr, [x2]
000112c8  str      wzr, [x3]
000112cc  str      wzr, [x4]
000112d0  ldr      x0, [x22]
000112d4  cbnz     x0, #0x112e4
000112d8  bl       #0x1da80
000112dc  str      x0, [x22]
000112e0  cbz      x0, #0x1138c
000112e4  cmp      w21, #0x17
000112e8  b.lo     #0x11310
000112ec  adrp     x1, #0x6000
000112f0  adrp     x2, #0x7000
000112f4  add      x1, x1, #0x76e
000112f8  add      x2, x2, #0xc18
000112fc  mov      w0, #6
00011300  mov      w3, w21
00011304  bl       #0x1dac0
00011308  mov      w0, #-0x26
0001130c  b        #0x1138c
00011310  cmp      w21, #0x16
00011314  b.eq     #0x11330
00011318  cmp      w21, #7
0001131c  b.ne     #0x11360
00011320  adrp     x8, #0x1f000
00011324  ldr      x8, [x8, #0x3c0]
00011328  ldrb     w8, [x8]
0001132c  b        #0x11384
00011330  adrp     x8, #0x161000
00011334  adrp     x9, #0x161000
00011338  mov      w0, wzr
0001133c  ldr      w8, [x8, #0x35c]
00011340  ldr      w9, [x9, #0x360]
00011344  cmp      w8, #0
00011348  cneg     w8, w8, mi
0001134c  cmp      w9, #0
00011350  cneg     w9, w9, mi
00011354  str      w8, [x19]
00011358  str      w9, [x20]
0001135c  b        #0x1138c
00011360  nop      
00011364  adr      x8, #0x1f008
00011368  ldr      x20, [x8, w21, uxtw #3]
0001136c  mov      x1, x20
00011370  bl       #0x1db10
00011374  cbz      x0, #0x1139c
00011378  mov      w1, wzr
0001137c  bl       #0x1db40
00011380  mov      w8, w0
00011384  mov      w0, wzr
00011388  str      w8, [x19]
0001138c  ldp      x20, x19, [sp, #0x20]
00011390  ldp      x22, x21, [sp, #0x10]
00011394  ldp      x29, x30, [sp], #0x30
00011398  ret      
0001139c  adrp     x1, #0x6000
000113a0  adrp     x2, #0x6000
000113a4  add      x1, x1, #0x76e
000113a8  add      x2, x2, #0xcb7
000113ac  mov      w0, #6
000113b0  mov      x3, x20
000113b4  bl       #0x1dac0
000113b8  b        #0x11308
000113bc  stp      d11, d10, [sp, #-0x50]!
000113c0  stp      d9, d8, [sp, #0x10]
000113c4  stp      x29, x30, [sp, #0x20]
000113c8  add      x29, sp, #0x20
000113cc  stp      x22, x21, [sp, #0x30]
000113d0  stp      x20, x19, [sp, #0x40]
000113d4  fcvt     d10, s1
000113d8  fcvt     d11, s0
000113dc  adrp     x22, #0x6000
000113e0  mov      w19, w3
000113e4  fmov     s8, s1
000113e8  fmov     s9, s0
000113ec  mov      w21, w2
000113f0  mov      w20, w1
000113f4  adrp     x1, #0x6000
000113f8  add      x22, x22, #0x46b
000113fc  adrp     x3, #0x6000
00011400  fmov     d0, d11
00011404  fmov     d1, d10
00011408  add      x1, x1, #0x76e
0001140c  add      x3, x3, #0xec4
00011410  mov      w0, #3
00011414  mov      x2, x22
00011418  mov      w4, w20
0001141c  mov      w5, w21
00011420  mov      w6, w19
00011424  bl       #0x1dac0
00011428  adrp     x1, #0x7000
0001142c  adrp     x3, #0x6000
00011430  fmov     d0, d11
00011434  fmov     d1, d10
00011438  add      x1, x1, #0x3d2
0001143c  add      x3, x3, #0x277
00011440  mov      w0, #3
00011444  mov      x2, x22
00011448  mov      w4, w20
0001144c  mov      w5, w21
00011450  mov      w6, w19
00011454  bl       #0x1dac0
00011458  cmp      w20, #0xa
0001145c  b.hs     #0x114f4
00011460  mov      w8, #0xd70a
00011464  mov      w10, #0xd70a
00011468  movk     w8, #0x3c23, lsl #16
0001146c  movk     w10, #0xbc23, lsl #16
00011470  sxtw     x9, w20
00011474  adrp     x11, #0xedc000
00011478  lsl      x9, x9, #2
0001147c  add      x11, x11, #0x4f8
00011480  fmov     s0, w8
00011484  adrp     x8, #0xedc000
00011488  adrp     x12, #0x20000
0001148c  mov      w0, w20
00011490  str      s9, [x11, x9]
00011494  add      x8, x8, #0x614
00011498  fcmp     s9, s0
0001149c  fmov     s0, w10
000114a0  adrp     x10, #0x20000
000114a4  add      x12, x12, #0xd2c
000114a8  add      x10, x10, #0xcfc
000114ac  str      s8, [x12, x9]
000114b0  str      w21, [x10, x9]
000114b4  cset     w10, gt
000114b8  fcmp     s9, s0
000114bc  cset     w11, lt
000114c0  orr      w10, w10, w11
000114c4  adrp     x11, #0xedc000
000114c8  add      x11, x11, #0x520
000114cc  str      w10, [x8, x9]
000114d0  str      w19, [x11, x9]
000114d4  bl       #0x1dec0
000114d8  ldp      x20, x19, [sp, #0x40]
000114dc  mov      w0, wzr
000114e0  ldp      x22, x21, [sp, #0x30]
000114e4  ldp      x29, x30, [sp, #0x20]
000114e8  ldp      d9, d8, [sp, #0x10]
000114ec  ldp      d11, d10, [sp], #0x50
000114f0  ret      
000114f4  mov      w0, #0x12
000114f8  bl       #0x1dfe0
000114fc  stp      d9, d8, [sp, #-0x30]!
00011500  stp      x29, x30, [sp, #0x10]
00011504  add      x29, sp, #0x10
00011508  str      x19, [sp, #0x20]
0001150c  fcvt     d9, s0
00011510  adrp     x19, #0x7000
00011514  fmov     s8, s0
00011518  adrp     x1, #0x6000
0001151c  add      x19, x19, #0xb6
00011520  adrp     x3, #0x7000
00011524  add      x1, x1, #0x76e
00011528  add      x3, x3, #0xc37
0001152c  fmov     d0, d9
00011530  mov      w0, #3
00011534  mov      x2, x19
00011538  bl       #0x1dac0
0001153c  adrp     x1, #0x7000
00011540  adrp     x3, #0x7000
00011544  fmov     d0, d9
00011548  add      x1, x1, #0x3d2
0001154c  add      x3, x3, #0x4fa
00011550  mov      w0, #3
00011554  mov      x2, x19
00011558  bl       #0x1dac0
0001155c  mov      w8, #0xcccd
00011560  movk     w8, #0x3d4c, lsl #16
00011564  fmov     s0, w8
00011568  adrp     x8, #0x7000
0001156c  fmul     s0, s8, s0
00011570  ldr      d9, [x8, #0xfd8]
00011574  adrp     x8, #0xedc000
00011578  fcvt     d0, s0
0001157c  str      s8, [x8, #0x610]
00011580  fmul     d0, d0, d9
00011584  bl       #0x1e070
00011588  mov      w8, #0xcccd
0001158c  movk     w8, #0xbd4c, lsl #16
00011590  fmov     s1, w8
00011594  fmul     s1, s8, s1
00011598  fcvt     d1, s1
0001159c  fmul     d1, d1, d9
000115a0  fmov     d9, d0
000115a4  fmov     d0, d1
000115a8  bl       #0x1e070
000115ac  fcmp     s8, #0.0
000115b0  adrp     x8, #0x20000
000115b4  ldp      x29, x30, [sp, #0x10]
000115b8  mov      w0, wzr
000115bc  fcsel    d0, d9, d0, gt
000115c0  ldr      x19, [sp, #0x20]
000115c4  fcvt     s0, d0
000115c8  str      s0, [x8, #0xd28]
000115cc  ldp      d9, d8, [sp], #0x30
000115d0  ret      
000115d4  stp      x29, x30, [sp, #-0x30]!
000115d8  str      x21, [sp, #0x10]
000115dc  mov      x29, sp
000115e0  stp      x20, x19, [sp, #0x20]
000115e4  adrp     x21, #0x7000
000115e8  mov      w19, w2
000115ec  mov      w20, w1
000115f0  adrp     x1, #0x6000
000115f4  add      x21, x21, #0x866
000115f8  adrp     x3, #0x6000
000115fc  add      x1, x1, #0x76e
00011600  add      x3, x3, #0x910
00011604  mov      w0, #3
00011608  mov      x2, x21
0001160c  mov      w4, w20
00011610  mov      w5, w19
00011614  bl       #0x1dac0
00011618  adrp     x1, #0x7000
0001161c  adrp     x3, #0x7000
00011620  add      x1, x1, #0x3d2
00011624  add      x3, x3, #0x87b
00011628  mov      w0, #3
0001162c  mov      x2, x21
00011630  mov      w4, w20
00011634  mov      w5, w19
00011638  bl       #0x1dac0
0001163c  mov      w0, w20
00011640  mov      w1, w19
00011644  bl       #0x1dd80
00011648  ldp      x20, x19, [sp, #0x20]
0001164c  mov      w0, wzr
00011650  ldr      x21, [sp, #0x10]
00011654  ldp      x29, x30, [sp], #0x30
00011658  ret      
0001165c  mov      w0, wzr
00011660  str      wzr, [x2]
00011664  ret      
00011668  mov      w0, wzr
0001166c  ret      
00011670  adrp     x8, #0x161000
00011674  adrp     x9, #0x161000
00011678  ldr      w8, [x8, #0x35c]
0001167c  str      w8, [x0]
00011680  ldr      w8, [x9, #0x360]
00011684  str      w8, [x1]
00011688  ret      
0001168c  sub      sp, sp, #0x160
00011690  stp      x29, x30, [sp, #0x100]
00011694  add      x29, sp, #0x100
00011698  stp      x28, x27, [sp, #0x110]
0001169c  stp      x26, x25, [sp, #0x120]
000116a0  stp      x24, x23, [sp, #0x130]
000116a4  stp      x22, x21, [sp, #0x140]
000116a8  stp      x20, x19, [sp, #0x150]
000116ac  stp      x3, x4, [sp, #0x30]
000116b0  mrs      x8, tpidr_el0
000116b4  str      x8, [sp, #0x40]
000116b8  adrp     x28, #0x1f000
000116bc  ldr      x8, [x8, #0x28]
000116c0  mov      x24, x6
000116c4  mov      x25, x5
000116c8  mov      w21, w2
000116cc  mov      w26, w1
000116d0  mov      w19, w0
000116d4  stur     x8, [x29, #-0x18]
000116d8  add      x27, sp, #0x60
000116dc  ldr      x28, [x28, #0x3d0]
000116e0  stp      xzr, xzr, [sp, #0x50]
000116e4  str      wzr, [sp, #0x4c]
000116e8  ldr      w23, [x28, #0x5c]
000116ec  bl       #0x1db60
000116f0  mov      w20, w0
000116f4  adrp     x0, #0x6000
000116f8  movi     v0.2d, #0000000000000000
000116fc  adrp     x2, #0x6000
00011700  add      x0, x0, #0x2bf
00011704  add      x2, x2, #0xc4d
00011708  add      x1, sp, #0x60
0001170c  ldr      w22, [x28, #0x58]
00011710  str      q0, [x27, #0x70]
00011714  stp      q0, q0, [sp, #0xb0]
00011718  stp      q0, q0, [sp, #0x90]
0001171c  stp      q0, q0, [sp, #0x70]
00011720  str      q0, [sp, #0x60]
00011724  bl       #0x1dc90
00011728  add      x0, sp, #0x60
0001172c  bl       #0x1dca0
00011730  str      w0, [x28, #0x70]
00011734  add      x8, sp, #0x54
00011738  add      x4, sp, #0x50
0001173c  add      x5, sp, #0x4c
00011740  add      x6, sp, #0x5c
00011744  add      x7, sp, #0x58
00011748  mov      w0, w20
0001174c  mov      w1, w19
00011750  mov      w2, w26
00011754  mov      w3, w21
00011758  str      x8, [sp]
0001175c  bl       #0x118e4
00011760  ldp      w26, w27, [sp, #0x58]
00011764  adrp     x9, #0x1f000
00011768  adrp     x1, #0x6000
0001176c  adrp     x2, #0x7000
00011770  adrp     x3, #0x6000
00011774  add      x1, x1, #0xf96
00011778  add      x2, x2, #0x5db
0001177c  str      w27, [x25]
00011780  add      x3, x3, #0x946
00011784  ldp      w25, w8, [sp, #0x4c]
00011788  str      w26, [x24]
0001178c  mov      w0, #3
00011790  ldr      x9, [x9, #0x3c8]
00011794  mov      w5, w26
00011798  ldr      x10, [sp, #0x30]
0001179c  mov      w7, w27
000117a0  ldr      x4, [x9, w20, uxtw #3]
000117a4  str      w8, [x10]
000117a8  ldr      x10, [sp, #0x38]
000117ac  str      w25, [x10]
000117b0  stp      w25, w21, [x28, #0x5c]
000117b4  ldp      w24, w21, [x28, #0x50]
000117b8  str      w8, [x28, #0x58]
000117bc  str      w22, [sp, #0x20]
000117c0  str      w8, [sp, #8]
000117c4  mov      w6, w21
000117c8  str      w23, [sp, #0x18]
000117cc  str      w25, [sp, #0x10]
000117d0  str      w24, [sp]
000117d4  bl       #0x1dac0
000117d8  mov      w8, #1
000117dc  cmp      w27, w24
000117e0  b.ne     #0x11810
000117e4  cmp      w26, w21
000117e8  b.ne     #0x11810
000117ec  cmp      w23, w25
000117f0  b.ne     #0x117fc
000117f4  mov      w8, wzr
000117f8  b        #0x11810
000117fc  cmp      w23, #6
00011800  cset     w8, hi
00011804  cmp      w25, #6
00011808  cset     w9, hi
0001180c  orr      w8, w8, w9
00011810  sub      w9, w20, #5
00011814  cmp      w9, #3
00011818  b.hi     #0x1183c
0001181c  nop      
00011820  adr      x10, #0x8020
00011824  adr      x11, #0x11834
00011828  ldrb     w12, [x10, x9]
0001182c  add      x11, x11, x12, lsl #2
00011830  br       x11
00011834  cmp      w22, w19
00011838  csinc    w8, w8, wzr, eq
0001183c  mov      w11, #8
00011840  adrp     x9, #0x161000
00011844  mov      w10, #0x500000
00011848  movk     w11, #0x50, lsl #16
0001184c  add      x9, x9, #0x368
00011850  mov      w12, #0x10
00011854  movk     w12, #0x50, lsl #16
00011858  strb     wzr, [x28, #0x74]
0001185c  str      xzr, [x9, x10]
00011860  mov      w10, #0x18
00011864  str      wzr, [x9, x11]
00011868  mov      w11, #0x30
0001186c  movk     w10, #0x50, lsl #16
00011870  movk     w11, #0xa0, lsl #16
00011874  str      xzr, [x9, x12]
00011878  mov      w12, #0x38
0001187c  movk     w12, #0xa0, lsl #16
00011880  cmp      w8, #0
00011884  str      wzr, [x9, x10]
00011888  mov      w10, #0x40
0001188c  str      xzr, [x9, x11]
00011890  mov      w11, #0x48
00011894  movk     w10, #0xa0, lsl #16
00011898  movk     w11, #0xa0, lsl #16
0001189c  str      wzr, [x9, x12]
000118a0  cset     w0, ne
000118a4  str      xzr, [x9, x10]
000118a8  str      wzr, [x9, x11]
000118ac  ldr      x9, [sp, #0x40]
000118b0  ldr      x9, [x9, #0x28]
000118b4  ldur     x10, [x29, #-0x18]
000118b8  cmp      x9, x10
000118bc  b.ne     #0x118e0
000118c0  ldp      x20, x19, [sp, #0x150]
000118c4  ldp      x22, x21, [sp, #0x140]
000118c8  ldp      x24, x23, [sp, #0x130]
000118cc  ldp      x26, x25, [sp, #0x120]
000118d0  ldp      x28, x27, [sp, #0x110]
000118d4  ldp      x29, x30, [sp, #0x100]
000118d8  add      sp, sp, #0x160
000118dc  ret      
000118e0  bl       #0x1e020
000118e4  sub      sp, sp, #0x120
000118e8  stp      x29, x30, [sp, #0xc0]
000118ec  add      x29, sp, #0xc0
000118f0  stp      x28, x27, [sp, #0xd0]
000118f4  stp      x26, x25, [sp, #0xe0]
000118f8  stp      x24, x23, [sp, #0xf0]
000118fc  stp      x22, x21, [sp, #0x100]
00011900  stp      x20, x19, [sp, #0x110]
00011904  mov      w20, w2
00011908  mov      w26, w0
0001190c  mrs      x27, tpidr_el0
00011910  adrp     x0, #0x6000
00011914  movi     v0.2d, #0000000000000000
00011918  adrp     x2, #0x6000
0001191c  mov      w21, w1
00011920  ldr      x8, [x27, #0x28]
00011924  add      x0, x0, #0x2bf
00011928  add      x2, x2, #0xc4d
0001192c  add      x1, sp, #0x30
00011930  ldr      x28, [x29, #0x60]
00011934  mov      x22, x7
00011938  mov      x23, x6
0001193c  mov      x24, x5
00011940  mov      x25, x4
00011944  mov      w19, w3
00011948  stur     x8, [x29, #-0x10]
0001194c  stp      q0, q0, [sp, #0x90]
00011950  stp      q0, q0, [sp, #0x70]
00011954  str      q0, [sp, #0x60]
00011958  stp      q0, q0, [sp, #0x40]
0001195c  str      q0, [sp, #0x30]
00011960  bl       #0x1dc90
00011964  add      x0, sp, #0x30
00011968  bl       #0x1dca0
0001196c  sub      w8, w26, #1
00011970  cmp      w8, #7
00011974  b.hi     #0x11a58
00011978  nop      
0001197c  adr      x9, #0x8024
00011980  adr      x10, #0x11990
00011984  ldrb     w11, [x9, x8]
00011988  add      x10, x10, x11, lsl #2
0001198c  br       x10
00011990  mov      w8, #3
00011994  mov      w9, #2
00011998  movk     w9, #0x1a00, lsl #16
0001199c  cmp      w20, w9
000119a0  str      w8, [x22]
000119a4  b.ne     #0x119fc
000119a8  mov      w8, #0x5888
000119ac  movk     w8, #1, lsl #16
000119b0  cmp      w21, w8
000119b4  b.eq     #0x11d68
000119b8  mov      w10, #0xb110
000119bc  mov      w9, w21
000119c0  movk     w10, #2, lsl #16
000119c4  cmp      w21, w10
000119c8  b.eq     #0x11e10
000119cc  mov      w8, #0xb110
000119d0  mov      w9, w21
000119d4  movk     w8, #2, lsl #16
000119d8  b        #0x11e10
000119dc  mov      w10, #3
000119e0  mov      w11, #8
000119e4  mov      w8, w21
000119e8  mov      w7, w20
000119ec  mov      w9, w21
000119f0  str      w10, [x22]
000119f4  str      w11, [x28]
000119f8  b        #0x11e3c
000119fc  mov      w8, #0xbb80
00011a00  mov      w9, #0x76ff
00011a04  movk     w9, #1, lsl #16
00011a08  cmp      w21, w9
00011a0c  b.le     #0x11b3c
00011a10  mov      w9, #0x621f
00011a14  movk     w9, #5, lsl #16
00011a18  cmp      w21, w9
00011a1c  b.gt     #0x11bd4
00011a20  mov      w8, #0xb10f
00011a24  movk     w8, #2, lsl #16
00011a28  cmp      w21, w8
00011a2c  b.gt     #0x11d1c
00011a30  mov      w10, #0x7700
00011a34  mov      w8, w21
00011a38  mov      w9, w21
00011a3c  movk     w10, #1, lsl #16
00011a40  cmp      w21, w10
00011a44  b.eq     #0x11e10
00011a48  mov      w10, #0xf400
00011a4c  mov      w8, #0xbb80
00011a50  movk     w10, #1, lsl #16
00011a54  b        #0x11d0c
00011a58  mov      w10, wzr
00011a5c  mov      w8, #0xcffffff
00011a60  cmp      w20, w8
00011a64  str      w20, [x22]
00011a68  b.gt     #0x11ba0
00011a6c  sub      w8, w20, #1
00011a70  cmp      w8, #5
00011a74  b.hi     #0x11cb0
00011a78  adrp     x9, #0x8000
00011a7c  add      x9, x9, #0x2c
00011a80  adr      x10, #0x11a90
00011a84  ldrb     w11, [x9, x8]
00011a88  add      x10, x10, x11, lsl #2
00011a8c  br       x10
00011a90  mov      w10, #1
00011a94  b        #0x11cb0
00011a98  mov      w7, #2
00011a9c  mov      w10, #8
00011aa0  movk     w7, #0x1a00, lsl #16
00011aa4  mov      w8, w21
00011aa8  mov      w9, w21
00011aac  cmp      w20, w7
00011ab0  str      w7, [x22]
00011ab4  str      w10, [x28]
00011ab8  b.eq     #0x11e3c
00011abc  cmp      w0, #4
00011ac0  b.hs     #0x11c78
00011ac4  adrp     x8, #0x8000
00011ac8  mov      w7, #3
00011acc  add      x8, x8, #0xe0
00011ad0  ldr      w8, [x8, w0, sxtw #2]
00011ad4  mov      w9, w8
00011ad8  b        #0x11e3c
00011adc  mov      w9, #3
00011ae0  mov      w8, #0xbb80
00011ae4  mov      w10, #0x76ff
00011ae8  movk     w10, #1, lsl #16
00011aec  cmp      w21, w10
00011af0  str      w9, [x22]
00011af4  b.le     #0x11b70
00011af8  mov      w9, #0x621f
00011afc  movk     w9, #5, lsl #16
00011b00  cmp      w21, w9
00011b04  b.gt     #0x11c48
00011b08  mov      w8, #0xb10f
00011b0c  movk     w8, #2, lsl #16
00011b10  cmp      w21, w8
00011b14  b.gt     #0x11d88
00011b18  mov      w9, #0x7700
00011b1c  mov      w8, w21
00011b20  movk     w9, #1, lsl #16
00011b24  cmp      w21, w9
00011b28  b.eq     #0x11e2c
00011b2c  mov      w9, #0xf400
00011b30  mov      w8, #0xbb80
00011b34  movk     w9, #1, lsl #16
00011b38  b        #0x11de8
00011b3c  mov      w8, #0xac43
00011b40  cmp      w21, w8
00011b44  b.le     #0x11c08
00011b48  mov      w8, #0xf9ff
00011b4c  cmp      w21, w8
00011b50  b.gt     #0x11d40
00011b54  mov      w8, w21
00011b58  mov      w9, w21
00011b5c  mov      w10, #0xac44
00011b60  cmp      w21, w10
00011b64  b.eq     #0x11e10
00011b68  mov      w10, #0xbb80
00011b6c  b        #0x11d54
00011b70  mov      w8, #0xac43
00011b74  cmp      w21, w8
00011b78  b.le     #0x11cc0
00011b7c  mov      w8, #0xf9ff
00011b80  cmp      w21, w8
00011b84  b.gt     #0x11da8
00011b88  mov      w8, w21
00011b8c  mov      w9, #0xac44
00011b90  cmp      w21, w9
00011b94  b.eq     #0x11e2c
00011b98  mov      w9, #0xbb80
00011b9c  b        #0x11dbc
00011ba0  mov      w8, #1
00011ba4  movk     w8, #0x1a00, lsl #16
00011ba8  cmp      w20, w8
00011bac  b.gt     #0x11c90
00011bb0  mov      w8, #0xd000000
00011bb4  cmp      w20, w8
00011bb8  b.eq     #0x11bcc
00011bbc  mov      w8, #1
00011bc0  movk     w8, #0x1a00, lsl #16
00011bc4  cmp      w20, w8
00011bc8  b.ne     #0x11cb0
00011bcc  mov      w10, #2
00011bd0  b        #0x11cb0
00011bd4  mov      w9, #0xc43f
00011bd8  movk     w9, #0xa, lsl #16
00011bdc  cmp      w21, w9
00011be0  b.gt     #0x11cf4
00011be4  mov      w10, #0x6220
00011be8  mov      w8, w21
00011bec  mov      w9, w21
00011bf0  movk     w10, #5, lsl #16
00011bf4  cmp      w21, w10
00011bf8  b.eq     #0x11e10
00011bfc  mov      w10, #0xdc00
00011c00  movk     w10, #5, lsl #16
00011c04  b        #0x11d54
00011c08  mov      w8, #0x2b11
00011c0c  cmp      w21, w8
00011c10  b.eq     #0x11d7c
00011c14  mov      w8, #0x5622
00011c18  cmp      w21, w8
00011c1c  b.eq     #0x11d7c
00011c20  mov      w8, #0xbb80
00011c24  mov      w9, #0xbb80
00011c28  mov      w10, #0x7d00
00011c2c  cmp      w21, w10
00011c30  b.ne     #0x11e10
00011c34  mov      w8, #0x7700
00011c38  mov      w9, #0x7700
00011c3c  movk     w8, #1, lsl #16
00011c40  movk     w9, #1, lsl #16
00011c44  b        #0x11e10
00011c48  mov      w9, #0xc43f
00011c4c  movk     w9, #0xa, lsl #16
00011c50  cmp      w21, w9
00011c54  b.gt     #0x11dd0
00011c58  mov      w9, #0x6220
00011c5c  mov      w8, w21
00011c60  movk     w9, #5, lsl #16
00011c64  cmp      w21, w9
00011c68  b.eq     #0x11e2c
00011c6c  mov      w9, #0xdc00
00011c70  movk     w9, #5, lsl #16
00011c74  b        #0x11dbc
00011c78  mov      w8, #0x5888
00011c7c  mov      w9, #0x5888
00011c80  movk     w8, #1, lsl #16
00011c84  mov      w7, w20
00011c88  movk     w9, #1, lsl #16
00011c8c  b        #0x11e3c
00011c90  mov      w8, #0x33000000
00011c94  cmp      w20, w8
00011c98  b.eq     #0x11cac
00011c9c  mov      w8, #2
00011ca0  movk     w8, #0x1a00, lsl #16
00011ca4  cmp      w20, w8
00011ca8  b.ne     #0x11cb0
00011cac  mov      w10, #4
00011cb0  mov      w8, w21
00011cb4  mov      w7, w20
00011cb8  mov      w9, w21
00011cbc  b        #0x11e38
00011cc0  mov      w8, #0x2b11
00011cc4  cmp      w21, w8
00011cc8  b.eq     #0x11df8
00011ccc  mov      w8, #0x5622
00011cd0  cmp      w21, w8
00011cd4  b.eq     #0x11df8
00011cd8  mov      w8, #0xbb80
00011cdc  mov      w9, #0x7d00
00011ce0  cmp      w21, w9
00011ce4  b.ne     #0x11e2c
00011ce8  mov      w8, #0x7700
00011cec  movk     w8, #1, lsl #16
00011cf0  b        #0x11e2c
00011cf4  mov      w9, #0xc440
00011cf8  movk     w9, #0xa, lsl #16
00011cfc  cmp      w21, w9
00011d00  b.eq     #0x11e00
00011d04  mov      w10, #0xb800
00011d08  movk     w10, #0xb, lsl #16
00011d0c  mov      w9, #0xbb80
00011d10  cmp      w21, w10
00011d14  b.eq     #0x11d70
00011d18  b        #0x11e10
00011d1c  mov      w10, #0xb110
00011d20  mov      w8, w21
00011d24  mov      w9, w21
00011d28  movk     w10, #2, lsl #16
00011d2c  cmp      w21, w10
00011d30  b.eq     #0x11e10
00011d34  mov      w10, #0xee00
00011d38  movk     w10, #2, lsl #16
00011d3c  b        #0x11d54
00011d40  mov      w8, #0xfa00
00011d44  cmp      w21, w8
00011d48  b.eq     #0x11d70
00011d4c  mov      w10, #0x5888
00011d50  movk     w10, #1, lsl #16
00011d54  mov      w8, #0xbb80
00011d58  mov      w9, #0xbb80
00011d5c  cmp      w21, w10
00011d60  b.ne     #0x11e10
00011d64  mov      w8, w21
00011d68  mov      w9, w21
00011d6c  b        #0x11e10
00011d70  mov      w8, #0xee00
00011d74  mov      w9, #0xee00
00011d78  b        #0x11e08
00011d7c  mov      w8, #0xac44
00011d80  mov      w9, #0xac44
00011d84  b        #0x11e10
00011d88  mov      w9, #0xb110
00011d8c  mov      w8, w21
00011d90  movk     w9, #2, lsl #16
00011d94  cmp      w21, w9
00011d98  b.eq     #0x11e2c
00011d9c  mov      w9, #0xee00
00011da0  movk     w9, #2, lsl #16
00011da4  b        #0x11dbc
00011da8  mov      w8, #0xfa00
00011dac  cmp      w21, w8
00011db0  b.eq     #0x11df0
00011db4  mov      w9, #0x5888
00011db8  movk     w9, #1, lsl #16
00011dbc  mov      w8, #0xbb80
00011dc0  cmp      w21, w9
00011dc4  b.ne     #0x11e2c
00011dc8  mov      w8, w21
00011dcc  b        #0x11e2c
00011dd0  mov      w9, #0xc440
00011dd4  movk     w9, #0xa, lsl #16
00011dd8  cmp      w21, w9
00011ddc  b.eq     #0x11e24
00011de0  mov      w9, #0xb800
00011de4  movk     w9, #0xb, lsl #16
00011de8  cmp      w21, w9
00011dec  b.ne     #0x11e2c
00011df0  mov      w8, #0xee00
00011df4  b        #0x11e28
00011df8  mov      w8, #0xac44
00011dfc  b        #0x11e2c
00011e00  mov      w8, #0xb110
00011e04  mov      w9, #0xb110
00011e08  movk     w8, #2, lsl #16
00011e0c  movk     w9, #2, lsl #16
00011e10  mov      w10, #8
00011e14  mov      w7, w20
00011e18  b        #0x11e38
00011e1c  mov      w10, #3
00011e20  b        #0x11cb0
00011e24  mov      w8, #0xb110
00011e28  movk     w8, #2, lsl #16
00011e2c  mov      w10, #8
00011e30  mov      w7, w20
00011e34  mov      w9, w8
00011e38  str      w10, [x28]
00011e3c  str      w8, [x23]
00011e40  adrp     x8, #0x1f000
00011e44  adrp     x1, #0x6000
00011e48  adrp     x2, #0x7000
00011e4c  adrp     x3, #0x6000
00011e50  add      x1, x1, #0xf96
00011e54  ldr      x8, [x8, #0x3c8]
00011e58  str      w9, [x25]
00011e5c  str      w7, [x24]
00011e60  add      x2, x2, #0x4c
00011e64  ldr      x4, [x8, w26, uxtw #3]
00011e68  add      x3, x3, #0x16f
00011e6c  ldr      w8, [x23]
00011e70  mov      w0, #3
00011e74  ldr      w10, [x22]
00011e78  mov      w5, w21
00011e7c  ldr      w11, [x28]
00011e80  mov      w6, w20
00011e84  str      w9, [sp, #0x20]
00011e88  str      w10, [sp, #0x10]
00011e8c  str      w11, [sp, #0x18]
00011e90  str      w8, [sp, #8]
00011e94  str      w19, [sp]
00011e98  bl       #0x1dac0
00011e9c  ldr      x8, [x27, #0x28]
00011ea0  ldur     x9, [x29, #-0x10]
00011ea4  cmp      x8, x9
00011ea8  b.ne     #0x11ecc
00011eac  ldp      x20, x19, [sp, #0x110]
00011eb0  ldp      x22, x21, [sp, #0x100]
00011eb4  ldp      x24, x23, [sp, #0xf0]
00011eb8  ldp      x26, x25, [sp, #0xe0]
00011ebc  ldp      x28, x27, [sp, #0xd0]
00011ec0  ldp      x29, x30, [sp, #0xc0]
00011ec4  add      sp, sp, #0x120
00011ec8  ret      
00011ecc  bl       #0x1e020
00011ed0  mov      w10, #8
00011ed4  adrp     x8, #0x161000
00011ed8  mov      w9, #0x500000
00011edc  movk     w10, #0x50, lsl #16
00011ee0  add      x8, x8, #0x368
00011ee4  mov      w11, #0x10
00011ee8  movk     w11, #0x50, lsl #16
00011eec  str      xzr, [x8, x9]
00011ef0  mov      w9, #0x18
00011ef4  str      wzr, [x8, x10]
00011ef8  mov      w10, #0x30
00011efc  movk     w9, #0x50, lsl #16
00011f00  movk     w10, #0xa0, lsl #16
00011f04  str      xzr, [x8, x11]
00011f08  mov      w11, #0x38
00011f0c  movk     w11, #0xa0, lsl #16
00011f10  str      wzr, [x8, x9]
00011f14  mov      w9, #0x40
00011f18  str      xzr, [x8, x10]
00011f1c  mov      w10, #0x48
00011f20  movk     w9, #0xa0, lsl #16
00011f24  movk     w10, #0xa0, lsl #16
00011f28  str      wzr, [x8, x11]
00011f2c  str      xzr, [x8, x9]
00011f30  str      wzr, [x8, x10]
00011f34  ret      
00011f38  sub      sp, sp, #0x110
00011f3c  stp      x29, x30, [sp, #0xb0]
00011f40  add      x29, sp, #0xb0
00011f44  stp      x28, x27, [sp, #0xc0]
00011f48  stp      x26, x25, [sp, #0xd0]
00011f4c  stp      x24, x23, [sp, #0xe0]
00011f50  stp      x22, x21, [sp, #0xf0]
00011f54  stp      x20, x19, [sp, #0x100]
00011f58  mrs      x8, tpidr_el0
00011f5c  mov      x27, x3
00011f60  mov      w23, w2
00011f64  mov      w19, w1
00011f68  str      x8, [sp, #8]
00011f6c  mov      w20, w0
00011f70  adrp     x1, #0x6000
00011f74  adrp     x2, #0x7000
00011f78  adrp     x3, #0x7000
00011f7c  mov      x25, x5
00011f80  mov      x26, x4
00011f84  ldr      x8, [x8, #0x28]
00011f88  add      x1, x1, #0xf96
00011f8c  add      x2, x2, #0x744
00011f90  add      x3, x3, #0x3aa
00011f94  mov      w0, #3
00011f98  mov      w4, w20
00011f9c  mov      w5, w19
00011fa0  stur     x8, [x29, #-0x10]
00011fa4  bl       #0x1dac0
00011fa8  bl       #0x1db80
00011fac  adrp     x28, #0x1f000
00011fb0  adrp     x0, #0x6000
00011fb4  movi     v0.2d, #0000000000000000
00011fb8  adrp     x2, #0x6000
00011fbc  add      x0, x0, #0x2bf
00011fc0  add      x2, x2, #0xc4d
00011fc4  ldr      x28, [x28, #0x3d0]
00011fc8  add      x1, sp, #0x20
00011fcc  stp      q0, q0, [sp, #0x80]
00011fd0  stp      w20, w19, [x28, #0x58]
00011fd4  str      w23, [x28, #0x60]
00011fd8  stp      q0, q0, [sp, #0x60]
00011fdc  stp      q0, q0, [sp, #0x40]
00011fe0  stp      q0, q0, [sp, #0x20]
00011fe4  bl       #0x1dc90
00011fe8  add      x0, sp, #0x20
00011fec  bl       #0x1dca0
00011ff0  str      w0, [x28, #0x70]
00011ff4  mov      w0, w20
00011ff8  mov      w1, w19
00011ffc  bl       #0x1db60
00012000  add      x8, sp, #0x18
00012004  add      x4, sp, #0x14
00012008  add      x5, sp, #0x10
0001200c  add      x6, sp, #0x20
00012010  add      x7, sp, #0x1c
00012014  mov      w1, w20
00012018  mov      w2, w19
0001201c  mov      w3, w23
00012020  mov      w24, w0
00012024  strb     wzr, [x28, #0x74]
00012028  str      wzr, [sp, #0x20]
0001202c  stp      xzr, xzr, [sp, #0x10]
00012030  str      w0, [x28, #0x10]
00012034  str      x8, [sp]
00012038  bl       #0x118e4
0001203c  ldp      w22, w21, [sp, #0x1c]
00012040  mov      w8, wzr
00012044  ldr      w9, [sp, #0x18]
00012048  mov      w10, #0xcffffff
0001204c  cmp      w19, w10
00012050  str      w21, [x27]
00012054  str      w22, [x26]
00012058  str      w9, [x25]
0001205c  stp      w21, w22, [x28, #0x50]
00012060  b.gt     #0x12090
00012064  sub      w9, w19, #1
00012068  cmp      w9, #5
0001206c  b.hi     #0x120e4
00012070  nop      
00012074  adr      x8, #0x8032
00012078  adr      x10, #0x12088
0001207c  ldrb     w11, [x8, x9]
00012080  add      x10, x10, x11, lsl #2
00012084  br       x10
00012088  mov      w8, #1
0001208c  b        #0x120e4
00012090  mov      w9, #1
00012094  movk     w9, #0x1a00, lsl #16
00012098  cmp      w19, w9
0001209c  b.gt     #0x120c4
000120a0  mov      w9, #0xd000000
000120a4  cmp      w19, w9
000120a8  b.eq     #0x120bc
000120ac  mov      w9, #1
000120b0  movk     w9, #0x1a00, lsl #16
000120b4  cmp      w19, w9
000120b8  b.ne     #0x120e4
000120bc  mov      w8, #2
000120c0  b        #0x120e4
000120c4  mov      w9, #0x33000000
000120c8  cmp      w19, w9
000120cc  b.eq     #0x120e0
000120d0  mov      w9, #2
000120d4  movk     w9, #0x1a00, lsl #16
000120d8  cmp      w19, w9
000120dc  b.ne     #0x120e4
000120e0  mov      w8, #4
000120e4  umull    x8, w8, w23
000120e8  tst      x8, #-0x100000000
000120ec  b.ne     #0x12570
000120f0  mov      w9, #0x7c
000120f4  adrp     x25, #0x161000
000120f8  movk     w9, #0xd0, lsl #16
000120fc  add      x25, x25, #0x368
00012100  mov      w10, #0x84
00012104  mov      w11, #0x8c
00012108  mov      w12, #0x9c
0001210c  movk     w10, #0xd0, lsl #16
00012110  mov      w26, #1
00012114  movk     w11, #0xd0, lsl #16
00012118  movi     v0.2d, #0000000000000000
0001211c  str      wzr, [x25, x9]
00012120  movk     w12, #0xd0, lsl #16
00012124  sub      w9, w24, #1
00012128  cmp      w9, #7
0001212c  str      w26, [x25, x10]
00012130  str      d0, [x25, x11]
00012134  strb     wzr, [x25, x12]
00012138  b.hi     #0x12448
0001213c  adrp     x10, #0x8000
00012140  add      x10, x10, #0x38
00012144  adr      x11, #0x12154
00012148  ldrb     w12, [x10, x9]
0001214c  add      x11, x11, x12, lsl #2
00012150  br       x11
00012154  mov      w9, #2
00012158  movk     w9, #0x1a00, lsl #16
0001215c  cmp      w19, w9
00012160  b.ne     #0x121fc
00012164  mov      w8, #0x5c
00012168  mov      w9, #0x2000
0001216c  movk     w8, #0xd0, lsl #16
00012170  str      w9, [x25, x8]
00012174  bl       #0x1dbb0
00012178  b        #0x12260
0001217c  cmp      w19, #1
00012180  mov      w8, #0x200
00012184  mov      w9, #0x100
00012188  mov      w10, #0x5c
0001218c  csel     w8, w9, w8, eq
00012190  mov      w9, #0x84
00012194  movk     w10, #0xd0, lsl #16
00012198  movk     w9, #0xd0, lsl #16
0001219c  mov      w0, wzr
000121a0  mov      w1, w20
000121a4  mov      w11, #3
000121a8  str      w8, [x25, x10]
000121ac  str      w11, [x25, x9]
000121b0  bl       #0x1dbc0
000121b4  b        #0x12448
000121b8  mov      w9, #2
000121bc  movk     w9, #0x1a00, lsl #16
000121c0  cmp      w19, w9
000121c4  b.ne     #0x1230c
000121c8  mov      w8, #0x5c
000121cc  mov      w9, #0x10000
000121d0  b        #0x122f8
000121d4  umull    x9, w20, w8
000121d8  tst      x9, #-0x100000000
000121dc  b.ne     #0x12570
000121e0  adrp     x10, #0x7000
000121e4  ucvtf    d0, w9
000121e8  ldr      d1, [x10, #0xea0]
000121ec  b        #0x12358
000121f0  mov      w8, #0x5c
000121f4  mov      w9, #0x1000
000121f8  b        #0x122f8
000121fc  umull    x9, w20, w8
00012200  tst      x9, #-0x100000000
00012204  b.ne     #0x12570
00012208  adrp     x10, #0x7000
0001220c  ucvtf    d0, w9
00012210  sbfiz    x8, x8, #5, #0x20
00012214  ldr      d1, [x10, #0xf68]
00012218  mov      w10, #0x5c
0001221c  movk     w10, #0xd0, lsl #16
00012220  cmp      x8, w8, sxtw
00012224  fmul     d0, d0, d1
00012228  fcvtzs   w9, d0
0001222c  str      w9, [x25, x10]
00012230  b.ne     #0x12570
00012234  adds     w9, w9, w8
00012238  b.vs     #0x12574
0001223c  subs     w9, w9, #1
00012240  b.vs     #0x12578
00012244  sdiv     w9, w9, w8
00012248  smull    x8, w8, w9
0001224c  cmp      x8, w8, sxtw
00012250  b.ne     #0x12570
00012254  mov      w9, #0x5c
00012258  movk     w9, #0xd0, lsl #16
0001225c  str      w8, [x25, x9]
00012260  adrp     x23, #0x7000
00012264  adrp     x24, #0x6000
00012268  add      x23, x23, #2
0001226c  adrp     x2, #0x7000
00012270  add      x24, x24, #0x71e
00012274  add      x2, x2, #0x30a
00012278  mov      w0, #3
0001227c  mov      x1, x23
00012280  mov      x3, x24
00012284  bl       #0x1dac0
00012288  adrp     x8, #0x1f000
0001228c  adrp     x10, #0x1f000
00012290  adrp     x2, #0x6000
00012294  mov      w9, #2
00012298  add      x2, x2, #0xcfd
0001229c  mov      w0, #3
000122a0  ldr      x8, [x8, #0x418]
000122a4  mov      x1, x23
000122a8  ldr      x10, [x10, #0x420]
000122ac  mov      x3, x24
000122b0  mov      w4, #2
000122b4  mov      w5, w21
000122b8  str      w9, [x8]
000122bc  str      w21, [x10]
000122c0  bl       #0x1dac0
000122c4  b        #0x12448
000122c8  mov      w9, #2
000122cc  movk     w9, #0x1a00, lsl #16
000122d0  cmp      w19, w9
000122d4  b.ne     #0x12340
000122d8  mov      w8, #0x5c
000122dc  mov      w9, #0x2000
000122e0  movk     w8, #0xd0, lsl #16
000122e4  str      w9, [x25, x8]
000122e8  bl       #0x1dbb0
000122ec  b        #0x12448
000122f0  mov      w8, #0x5c
000122f4  mov      w9, #0x2000
000122f8  movk     w8, #0xd0, lsl #16
000122fc  str      w9, [x25, x8]
00012300  b        #0x12448
00012304  mov      w8, #3
00012308  b        #0x120e4
0001230c  mov      w9, #0x1f40
00012310  cmp      w20, w9
00012314  b.ne     #0x123a8
00012318  mov      w10, #0x7c
0001231c  mov      w12, #0x5c
00012320  mov      w13, #0x84
00012324  movk     w10, #0xd0, lsl #16
00012328  mov      w11, #0xa
0001232c  movk     w12, #0xd0, lsl #16
00012330  mov      w9, #0x800
00012334  movk     w13, #0xd0, lsl #16
00012338  mov      w14, #1
0001233c  b        #0x123d8
00012340  umull    x9, w20, w8
00012344  tst      x9, #-0x100000000
00012348  b.ne     #0x12570
0001234c  adrp     x10, #0x7000
00012350  ucvtf    d0, w9
00012354  ldr      d1, [x10, #0xf68]
00012358  fmul     d0, d0, d1
0001235c  mov      w10, #0x5c
00012360  movk     w10, #0xd0, lsl #16
00012364  sbfiz    x8, x8, #5, #0x20
00012368  cmp      x8, w8, sxtw
0001236c  fcvtzs   w9, d0
00012370  str      w9, [x25, x10]
00012374  b.ne     #0x12570
00012378  adds     w9, w9, w8
0001237c  b.vs     #0x12574
00012380  subs     w9, w9, #1
00012384  b.vs     #0x12578
00012388  sdiv     w9, w9, w8
0001238c  smull    x8, w8, w9
00012390  cmp      x8, w8, sxtw
00012394  b.ne     #0x12570
00012398  mov      w9, #0x5c
0001239c  movk     w9, #0xd0, lsl #16
000123a0  str      w8, [x25, x9]
000123a4  b        #0x12448
000123a8  lsr      w9, w20, #7
000123ac  cmp      w9, #0x7c
000123b0  b.hi     #0x123e8
000123b4  mov      w10, #0x7c
000123b8  mov      w12, #0x5c
000123bc  mov      w13, #0x84
000123c0  movk     w10, #0xd0, lsl #16
000123c4  mov      w11, #6
000123c8  movk     w12, #0xd0, lsl #16
000123cc  mov      w9, #0x800
000123d0  movk     w13, #0xd0, lsl #16
000123d4  mov      w14, #2
000123d8  str      w11, [x25, x10]
000123dc  str      w9, [x25, x12]
000123e0  str      w14, [x25, x13]
000123e4  b        #0x123f8
000123e8  mov      w10, #0x5c
000123ec  mov      w9, #0x1000
000123f0  movk     w10, #0xd0, lsl #16
000123f4  str      w9, [x25, x10]
000123f8  sbfiz    x8, x8, #5, #0x20
000123fc  cmp      x8, w8, sxtw
00012400  b.ne     #0x12570
00012404  adds     w9, w9, w8
00012408  b.vs     #0x12574
0001240c  subs     w9, w9, #1
00012410  b.vs     #0x12578
00012414  sdiv     w9, w9, w8
00012418  smull    x8, w8, w9
0001241c  cmp      x8, w8, sxtw
00012420  b.ne     #0x12570
00012424  mov      w9, #0x5c
00012428  adrp     x0, #0x1f000
0001242c  movk     w9, #0xd0, lsl #16
00012430  mov      w2, #0x3e0
00012434  mov      w1, wzr
00012438  movk     w2, #0x14, lsl #16
0001243c  str      w8, [x25, x9]
00012440  ldr      x0, [x0, #0x410]
00012444  bl       #0x1e060
00012448  mov      w8, #0x5c
0001244c  adrp     x1, #0x6000
00012450  movk     w8, #0xd0, lsl #16
00012454  adrp     x2, #0x6000
00012458  adrp     x3, #0x7000
0001245c  add      x1, x1, #0xf96
00012460  add      x2, x2, #0x65d
00012464  add      x3, x3, #0x3aa
00012468  ldr      w4, [x25, x8]
0001246c  mov      w0, #3
00012470  mov      w5, w21
00012474  mov      w6, w22
00012478  bl       #0x1dac0
0001247c  mov      w8, #0x64
00012480  mov      w9, #0x28
00012484  mov      w10, #0x70
00012488  mov      w11, #0x80
0001248c  add      x12, x25, #0x500, lsl #12
00012490  adrp     x2, #0x1c000
00012494  movk     w8, #0xd0, lsl #16
00012498  movk     w9, #0x50, lsl #16
0001249c  movk     w10, #0xd0, lsl #16
000124a0  movk     w11, #0xd0, lsl #16
000124a4  add      x0, x12, #0x20
000124a8  add      x2, x2, #0xd90
000124ac  mov      x1, xzr
000124b0  mov      x3, xzr
000124b4  str      w26, [x25, x8]
000124b8  strb     w26, [x25, x9]
000124bc  str      wzr, [x25, x10]
000124c0  str      wzr, [x25, x11]
000124c4  bl       #0x1dbd0
000124c8  cbz      w0, #0x124f4
000124cc  mov      w21, w0
000124d0  bl       #0x1dbe0
000124d4  adrp     x1, #0x6000
000124d8  adrp     x2, #0x6000
000124dc  mov      x4, x0
000124e0  add      x1, x1, #0xf96
000124e4  add      x2, x2, #0xa1d
000124e8  mov      w0, #6
000124ec  mov      w3, w21
000124f0  bl       #0x1dac0
000124f4  mov      w8, #0x74
000124f8  mov      w10, #0x78
000124fc  adrp     x1, #0x6000
00012500  adrp     x2, #0x7000
00012504  adrp     x3, #0x7000
00012508  movk     w8, #0xd0, lsl #16
0001250c  mov      w9, #1
00012510  movk     w10, #0xd0, lsl #16
00012514  add      x1, x1, #0xf96
00012518  add      x2, x2, #0x76b
0001251c  add      x3, x3, #0x3aa
00012520  mov      w0, #3
00012524  mov      w4, w20
00012528  mov      w5, w19
0001252c  strb     w9, [x25, x8]
00012530  str      wzr, [x25, x10]
00012534  str      w9, [x28, #0x8c]
00012538  bl       #0x1dac0
0001253c  ldr      x8, [sp, #8]
00012540  ldr      x8, [x8, #0x28]
00012544  ldur     x9, [x29, #-0x10]
00012548  cmp      x8, x9
0001254c  b.ne     #0x1257c
00012550  ldp      x20, x19, [sp, #0x100]
00012554  ldp      x22, x21, [sp, #0xf0]
00012558  ldp      x24, x23, [sp, #0xe0]
0001255c  ldp      x26, x25, [sp, #0xd0]
00012560  ldp      x28, x27, [sp, #0xc0]
00012564  ldp      x29, x30, [sp, #0xb0]
00012568  add      sp, sp, #0x110
0001256c  ret      
00012570  bl       #0x1db90
00012574  bl       #0x1daf0
00012578  bl       #0x1dba0
0001257c  bl       #0x1e020
00012580  stp      x29, x30, [sp, #-0x40]!
00012584  stp      x24, x23, [sp, #0x10]
00012588  mov      x29, sp
0001258c  stp      x22, x21, [sp, #0x20]
00012590  stp      x20, x19, [sp, #0x30]
00012594  mov      w20, #0x64
00012598  mov      w8, #0x80
0001259c  movk     w20, #0xd0, lsl #16
000125a0  movk     w8, #0xd0, lsl #16
000125a4  adrp     x19, #0x161000
000125a8  adrp     x1, #0x6000
000125ac  add      x19, x19, #0x368
000125b0  adrp     x2, #0x6000
000125b4  adrp     x3, #0x6000
000125b8  add      x1, x1, #0xf96
000125bc  ldr      w4, [x19, x20]
000125c0  add      x2, x2, #0x687
000125c4  ldr      w5, [x19, x8]
000125c8  add      x3, x3, #0xedb
000125cc  mov      w0, #3
000125d0  bl       #0x1dac0
000125d4  ldr      w8, [x19, x20]
000125d8  cmp      w8, #1
000125dc  b.ne     #0x1276c
000125e0  mov      w8, #0x28
000125e4  mov      w9, #0x80
000125e8  movk     w8, #0x50, lsl #16
000125ec  movk     w9, #0xd0, lsl #16
000125f0  ldrb     w10, [x19, x8]
000125f4  ldr      w8, [x19, x9]
000125f8  cbz      w10, #0x12654
000125fc  cbnz     w8, #0x12654
00012600  mov      w24, #0x80
00012604  adrp     x20, #0x6000
00012608  adrp     x21, #0x6000
0001260c  adrp     x22, #0x6000
00012610  mov      w23, wzr
00012614  movk     w24, #0xd0, lsl #16
00012618  add      x20, x20, #0xf96
0001261c  add      x21, x21, #0x37e
00012620  add      x22, x22, #0xedb
00012624  adds     w4, w23, #1
00012628  b.vs     #0x1279c
0001262c  mov      w0, #3
00012630  mov      x1, x20
00012634  mov      x2, x21
00012638  mov      x3, x22
0001263c  bl       #0x1dac0
00012640  mov      w0, #0x7d0
00012644  bl       #0x1dbf0
00012648  ldr      w8, [x19, x24]
0001264c  add      w23, w23, #1
00012650  cbz      w8, #0x12624
00012654  mov      w9, #0x29
00012658  cmp      w8, #2
0001265c  movk     w9, #0x50, lsl #16
00012660  strb     wzr, [x19, x9]
00012664  b.ne     #0x12684
00012668  mov      w20, #0x80
0001266c  movk     w20, #0xd0, lsl #16
00012670  mov      w0, #0x7d0
00012674  bl       #0x1dbf0
00012678  ldr      w8, [x19, x20]
0001267c  cmp      w8, #2
00012680  b.eq     #0x12670
00012684  mov      w8, #0x20
00012688  mov      w20, #0x28
0001268c  movk     w8, #0x50, lsl #16
00012690  movk     w20, #0x50, lsl #16
00012694  mov      x1, xzr
00012698  ldr      x0, [x19, x8]
0001269c  strb     wzr, [x19, x20]
000126a0  bl       #0x1dc00
000126a4  mov      w8, #0x64
000126a8  mov      w0, #0x7d0
000126ac  movk     w8, #0xd0, lsl #16
000126b0  str      wzr, [x19, x8]
000126b4  bl       #0x1dbf0
000126b8  mov      w8, #0x68
000126bc  mov      w9, #0x500000
000126c0  movk     w8, #0xd0, lsl #16
000126c4  mov      w10, #1
000126c8  mov      w11, #8
000126cc  mov      x0, x19
000126d0  str      xzr, [x19, x9]
000126d4  mov      w9, #0x18
000126d8  strb     w10, [x19, x8]
000126dc  mov      w8, #0x10
000126e0  movk     w8, #0x50, lsl #16
000126e4  movk     w9, #0x50, lsl #16
000126e8  mov      w10, #0x38
000126ec  movk     w11, #0x50, lsl #16
000126f0  movk     w10, #0xa0, lsl #16
000126f4  mov      w1, wzr
000126f8  str      xzr, [x19, x8]
000126fc  mov      w8, #0x70
00012700  str      wzr, [x19, x9]
00012704  mov      w9, #0x30
00012708  movk     w8, #0xd0, lsl #16
0001270c  movk     w9, #0xa0, lsl #16
00012710  mov      w2, #0x500000
00012714  str      wzr, [x19, x11]
00012718  strh     wzr, [x19, x20]
0001271c  str      wzr, [x19, x8]
00012720  mov      w8, #0x40
00012724  str      xzr, [x19, x9]
00012728  mov      w9, #0x48
0001272c  movk     w8, #0xa0, lsl #16
00012730  movk     w9, #0xa0, lsl #16
00012734  str      wzr, [x19, x10]
00012738  str      xzr, [x19, x8]
0001273c  str      wzr, [x19, x9]
00012740  bl       #0x1e060
00012744  add      x8, x19, #0x500, lsl #12
00012748  mov      w1, wzr
0001274c  add      x0, x8, #0x2a
00012750  mov      w2, #0x500000
00012754  bl       #0x1e060
00012758  add      x8, x19, #0xa00, lsl #12
0001275c  mov      w1, wzr
00012760  add      x0, x8, #0x5a
00012764  mov      w2, #0x300000
00012768  bl       #0x1e060
0001276c  ldp      x20, x19, [sp, #0x30]
00012770  adrp     x1, #0x6000
00012774  adrp     x2, #0x6000
00012778  ldp      x22, x21, [sp, #0x20]
0001277c  adrp     x3, #0x6000
00012780  add      x1, x1, #0xf96
00012784  ldp      x24, x23, [sp, #0x10]
00012788  add      x2, x2, #0x6a9
0001278c  add      x3, x3, #0xedb
00012790  mov      w0, #3
00012794  ldp      x29, x30, [sp], #0x40
00012798  b        #0x1dac0
0001279c  bl       #0x1daf0
000127a0  sub      sp, sp, #0x1c0
000127a4  str      d8, [sp, #0x150]
000127a8  stp      x29, x30, [sp, #0x160]
000127ac  add      x29, sp, #0x160
000127b0  stp      x28, x27, [sp, #0x170]
000127b4  stp      x26, x25, [sp, #0x180]
000127b8  stp      x24, x23, [sp, #0x190]
000127bc  stp      x22, x21, [sp, #0x1a0]
000127c0  stp      x20, x19, [sp, #0x1b0]
000127c4  mrs      x8, tpidr_el0
000127c8  mov      w0, wzr
000127cc  str      x8, [sp, #0x98]
000127d0  mov      w1, wzr
000127d4  ldr      x8, [x8, #0x28]
000127d8  mov      w2, #-0x10
000127dc  stur     x8, [x29, #-0x20]
000127e0  bl       #0x1dc60
000127e4  mov      w0, wzr
000127e8  mov      w1, #1
000127ec  bl       #0x1dc70
000127f0  adrp     x1, #0x7000
000127f4  mov      w0, #0xf
000127f8  add      x1, x1, #0x64e
000127fc  bl       #0x1dc80
00012800  adrp     x1, #0x6000
00012804  adrp     x2, #0x6000
00012808  adrp     x3, #0x7000
0001280c  add      x1, x1, #0xf96
00012810  add      x2, x2, #0x3bc
00012814  add      x3, x3, #0x3bf
00012818  mov      w0, #3
0001281c  bl       #0x1dac0
00012820  mov      w21, #0x28
00012824  adrp     x20, #0x161000
00012828  movk     w21, #0x50, lsl #16
0001282c  mov      w8, #0x101
00012830  add      x20, x20, #0x368
00012834  mov      w24, #0x98
00012838  movk     w24, #0xd0, lsl #16
0001283c  adrp     x11, #0x1f000
00012840  strh     w8, [x20, x21]
00012844  mov      w8, #0x5a
00012848  movk     w8, #0xc0, lsl #16
0001284c  mov      w9, #0x46
00012850  add      x8, x20, x8
00012854  str      wzr, [x20, x24]
00012858  ldr      x11, [x11, #0x3d0]
0001285c  movk     w9, #0x10, lsl #16
00012860  mov      x10, #0x3fa0000000000000
00012864  movi     v8.2s, #3, msl #8
00012868  str      x8, [sp, #0x90]
0001286c  add      x8, x20, #0x500, lsl #12
00012870  add      x8, x8, #0x2a
00012874  mov      w28, #0x400000
00012878  mov      w27, #-0xffffffff80000000
0001287c  dup      v0.2d, x10
00012880  stur     x8, [x29, #-0xa8]
00012884  add      x8, x9, #0x100, lsl #12
00012888  str      q0, [sp, #0xa0]
0001288c  str      x8, [sp, #0x80]
00012890  mov      w8, #0x5a
00012894  movk     w8, #0xa0, lsl #16
00012898  add      x8, x20, x8
0001289c  str      x8, [sp, #0x88]
000128a0  mov      w8, #0x5a
000128a4  movk     w8, #0xb0, lsl #16
000128a8  add      x8, x20, x8
000128ac  str      x8, [sp, #0x78]
000128b0  mov      w8, #0x10
000128b4  mov      w9, #0x500000
000128b8  movk     w8, #0x50, lsl #16
000128bc  mov      w10, #0x5c
000128c0  movk     w10, #0xd0, lsl #16
000128c4  ldr      w19, [x11, #0x5c]
000128c8  ldr      x9, [x20, x9]
000128cc  ldr      x8, [x20, x8]
000128d0  ldr      w25, [x20, x10]
000128d4  mov      w10, #2
000128d8  ldr      w22, [x11, #0x10]
000128dc  subs     x8, x8, x9
000128e0  mov      w9, #0x80
000128e4  movk     w9, #0xd0, lsl #16
000128e8  str      w10, [x20, x9]
000128ec  b.lo     #0x139d0
000128f0  mov      w9, w25
000128f4  mov      x23, x11
000128f8  sxtw     x26, w9
000128fc  cmp      x8, x26
00012900  b.lo     #0x129c4
00012904  mov      w8, #8
00012908  add      x3, x20, #0x400, lsl #12
0001290c  movk     w8, #0x50, lsl #16
00012910  mov      x0, x20
00012914  mov      w1, #0x400000
00012918  mov      w4, w25
0001291c  ldr      w2, [x20, x8]
00012920  bl       #0x1dc40
00012924  mov      w9, #8
00012928  movk     w9, #0x50, lsl #16
0001292c  ldr      w8, [x20, x9]
00012930  adds     w8, w8, w25
00012934  b.vs     #0x13970
00012938  mov      w10, #8
0001293c  str      w8, [x20, x9]
00012940  movk     w10, #0x50, lsl #16
00012944  mov      w9, #0x500000
00012948  cmp      w8, #0x400, lsl #12
0001294c  b.lt     #0x12960
00012950  adds     w8, w8, #0x400, lsl #12
00012954  b.vs     #0x13970
00012958  and      w8, w8, #0x3fffff
0001295c  str      w8, [x20, x10]
00012960  ldr      x8, [x20, x9]
00012964  adds     x8, x8, x26
00012968  b.hs     #0x13970
0001296c  cmp      w25, #1
00012970  str      x8, [x20, x9]
00012974  b.lt     #0x129c4
00012978  cmp      w19, #1
0001297c  str      wzr, [x20, x24]
00012980  b.eq     #0x12a54
00012984  cmp      w19, #3
00012988  b.eq     #0x12a14
0001298c  cmp      w19, #5
00012990  b.ne     #0x12ab8
00012994  mov      x0, x26
00012998  bl       #0x1dcc0
0001299c  add      x8, x26, #7
000129a0  mov      w9, #0xfffffff
000129a4  lsr      x8, x8, #3
000129a8  cmp      x8, x9
000129ac  csel     x8, x8, x9, lo
000129b0  cmp      x8, #4
000129b4  b.hs     #0x12be4
000129b8  mov      x8, xzr
000129bc  mov      x9, x0
000129c0  b        #0x12c24
000129c4  mov      w0, #0x2710
000129c8  bl       #0x1dbf0
000129cc  mov      w8, #0x9c
000129d0  movk     w8, #0xd0, lsl #16
000129d4  ldrb     w8, [x20, x8]
000129d8  cbz      w8, #0x12a0c
000129dc  ldr      w8, [x20, x24]
000129e0  adds     w8, w8, #1
000129e4  b.hs     #0x13970
000129e8  mov      w10, #0x29
000129ec  cmp      w8, #0x3e8
000129f0  movk     w10, #0x50, lsl #16
000129f4  csel     w8, wzr, w8, hi
000129f8  str      w8, [x20, x24]
000129fc  ldrb     w9, [x20, x10]
00012a00  csel     w9, wzr, w9, hi
00012a04  strb     w9, [x20, x10]
00012a08  b        #0x138d0
00012a0c  str      wzr, [x20, x24]
00012a10  b        #0x138d0
00012a14  movi     v0.2d, #0000000000000000
00012a18  mov      x8, xzr
00012a1c  lsr      w9, w25, #3
00012a20  cmp      x8, x26
00012a24  b.ge     #0x12ad4
00012a28  add      x10, x20, x8
00012a2c  add      x8, x8, #8
00012a30  cmp      w8, w27
00012a34  ldr      d1, [x10, x28]
00012a38  sshr     v1.2s, v1.2s, #0x10
00012a3c  abs      v1.2s, v1.2s
00012a40  sshll    v1.2d, v1.2s, #0
00012a44  scvtf    v1.2d, v1.2d
00012a48  fadd     v0.2d, v0.2d, v1.2d
00012a4c  b.ne     #0x12a20
00012a50  b        #0x13970
00012a54  add      x9, x20, #0x400, lsl #12
00012a58  movi     d0, #0000000000000000
00012a5c  movi     d1, #0000000000000000
00012a60  mov      x8, xzr
00012a64  add      x10, x9, #2
00012a68  lsr      w9, w25, #2
00012a6c  cmp      x8, x26
00012a70  b.ge     #0x12b34
00012a74  ldursh   w11, [x10, #-2]
00012a78  add      x8, x8, #4
00012a7c  ldrsh    w12, [x10]
00012a80  add      x10, x10, #4
00012a84  cmp      w11, #0
00012a88  cneg     w11, w11, mi
00012a8c  cmp      w12, #0
00012a90  cneg     w12, w12, mi
00012a94  and      w11, w11, #0xffff
00012a98  and      w12, w12, #0xffff
00012a9c  cmp      w8, w27
00012aa0  ucvtf    d2, w11
00012aa4  ucvtf    d3, w12
00012aa8  fadd     d1, d1, d2
00012aac  fadd     d0, d0, d3
00012ab0  b.ne     #0x12a6c
00012ab4  b        #0x13970
00012ab8  adrp     x8, #0x161000
00012abc  ldr      w19, [x8, #0x35c]
00012ac0  adrp     x8, #0x161000
00012ac4  ldr      w21, [x8, #0x360]
00012ac8  cmn      w19, w21
00012acc  b.vc     #0x12ba4
00012ad0  b        #0x13970
00012ad4  ldr      q2, [sp, #0xa0]
00012ad8  scvtf    d1, w9
00012adc  mov      w11, #0x3ff
00012ae0  fmul     v0.2d, v0.2d, v2.2d
00012ae4  dup      v1.2d, v1.d[0]
00012ae8  fdiv     v0.2d, v0.2d, v1.2d
00012aec  movi     v1.2d, #0000000000000000
00012af0  fcvtzs   v0.2d, v0.2d
00012af4  xtn      v0.2s, v0.2d
00012af8  smax     v0.2s, v0.2s, v1.2s
00012afc  cmhi     v1.2s, v8.2s, v0.2s
00012b00  mov      w9, v0.s[1]
00012b04  fmov     w10, s1
00012b08  mov      w8, v1.s[1]
00012b0c  tst      w10, #1
00012b10  fmov     w10, s0
00012b14  csel     x10, x10, x11, ne
00012b18  tst      w8, #1
00012b1c  csel     x8, x9, x11, ne
00012b20  nop      
00012b24  adr      x9, #0x8118
00012b28  ldr      d0, [x9, x10, lsl #3]
00012b2c  ldr      d1, [x9, x8, lsl #3]
00012b30  b        #0x12b84
00012b34  mov      x8, #0x3fa0000000000000
00012b38  scvtf    d3, w9
00012b3c  mov      w10, #0x3ff
00012b40  fmov     d2, x8
00012b44  fmul     d1, d1, d2
00012b48  fmul     d0, d0, d2
00012b4c  fdiv     d1, d1, d3
00012b50  fdiv     d0, d0, d3
00012b54  fcvtzs   w8, d1
00012b58  bic      w8, w8, w8, asr #31
00012b5c  cmp      w8, #0x3ff
00012b60  csel     w8, w8, w10, lo
00012b64  fcvtzs   w9, d0
00012b68  bic      w9, w9, w9, asr #31
00012b6c  cmp      w9, #0x3ff
00012b70  csel     w9, w9, w10, lo
00012b74  nop      
00012b78  adr      x10, #0x8118
00012b7c  ldr      d0, [x10, w8, uxtw #3]
00012b80  ldr      d1, [x10, w9, uxtw #3]
00012b84  fcvtzs   w19, d0
00012b88  adrp     x8, #0x161000
00012b8c  fcvtzs   w21, d1
00012b90  str      w19, [x8, #0x35c]
00012b94  adrp     x8, #0x161000
00012b98  str      w21, [x8, #0x360]
00012b9c  cmn      w19, w21
00012ba0  b.vs     #0x13970
00012ba4  mov      w21, #0x28
00012ba8  sub      w8, w22, #1
00012bac  movk     w21, #0x50, lsl #16
00012bb0  cmp      w8, #7
00012bb4  b.hi     #0x138d0
00012bb8  nop      
00012bbc  adr      x11, #0x8040
00012bc0  adr      x9, #0x12bd0
00012bc4  ldrh     w10, [x11, x8, lsl #1]
00012bc8  add      x9, x9, x10, lsl #2
00012bcc  br       x9
00012bd0  cmp      w25, #0
00012bd4  b.le     #0x138d0
00012bd8  cmp      w22, #1
00012bdc  b.ne     #0x136d0
00012be0  b        #0x13870
00012be4  add      x8, x8, #1
00012be8  mov      w10, #4
00012bec  and      x9, x8, #3
00012bf0  tst      x8, #3
00012bf4  csel     x9, x10, x9, eq
00012bf8  add      x11, x20, #0x400, lsl #12
00012bfc  sub      x10, x8, x9
00012c00  mov      x12, x0
00012c04  lsl      x8, x10, #3
00012c08  add      x9, x0, x8
00012c0c  ld2      {v0.4s, v1.4s}, [x11], #32
00012c10  fcvtzs   v2.4s, v0.4s, #0x1f
00012c14  subs     x10, x10, #4
00012c18  fcvtzs   v3.4s, v1.4s, #0x1f
00012c1c  st2      {v2.4s, v3.4s}, [x12], #32
00012c20  b.ne     #0x12c0c
00012c24  cmp      x8, x26
00012c28  b.ge     #0x13580
00012c2c  add      x10, x20, x8
00012c30  add      x8, x8, #8
00012c34  cmp      w8, w27
00012c38  ldr      d0, [x10, x28]
00012c3c  fcvtzs   v0.2s, v0.2s, #0x1f
00012c40  str      d0, [x9], #8
00012c44  b.eq     #0x13970
00012c48  b        #0x12c24
00012c4c  mov      w9, #0x5a
00012c50  add      x0, x20, #0x400, lsl #12
00012c54  ldp      w8, w2, [x23, #0x58]
00012c58  movk     w9, #0xc0, lsl #16
00012c5c  mov      w1, w25
00012c60  add      x3, x20, x9
00012c64  str      w8, [sp, #0x64]
00012c68  str      w2, [sp, #0x5c]
00012c6c  bl       #0x1dd10
00012c70  adrp     x8, #0xedc000
00012c74  adrp     x9, #0xedc000
00012c78  mov      w24, w0
00012c7c  ldr      w19, [x8, #0x974]
00012c80  adrp     x8, #0xedc000
00012c84  ldr      w12, [x9, #0x988]
00012c88  ldr      w21, [x8, #0x978]
00012c8c  adrp     x8, #0xedc000
00012c90  ldr      w26, [x8, #0x97c]
00012c94  adrp     x8, #0xedc000
00012c98  ldr      w11, [x8, #0x980]
00012c9c  adrp     x8, #0xedc000
00012ca0  ldr      w22, [x8, #0x984]
00012ca4  adrp     x8, #0xed9000
00012ca8  stp      w12, w11, [sp, #0x70]
00012cac  ldrb     w8, [x8, #0x42c]
00012cb0  cbz      w8, #0x12cf8
00012cb4  adrp     x1, #0x6000
00012cb8  adrp     x2, #0x7000
00012cbc  adrp     x3, #0x6000
00012cc0  mov      w0, #3
00012cc4  add      x1, x1, #0xf96
00012cc8  add      x2, x2, #0xd8c
00012ccc  add      x3, x3, #0xc8
00012cd0  mov      w4, w19
00012cd4  mov      w5, w21
00012cd8  mov      w6, w26
00012cdc  mov      w7, w11
00012ce0  mov      w8, #1
00012ce4  str      w12, [sp, #8]
00012ce8  str      w22, [sp]
00012cec  str      w8, [sp, #0x10]
00012cf0  bl       #0x1dac0
00012cf4  ldp      w12, w11, [sp, #0x70]
00012cf8  mov      w10, #0x8c
00012cfc  movk     w10, #0xd0, lsl #16
00012d00  ldr      w8, [x20, x10]
00012d04  adds     w8, w8, #1
00012d08  b.hs     #0x13970
00012d0c  mov      w9, #0x90
00012d10  cmp      w8, #0x10, lsl #12
00012d14  movk     w9, #0xd0, lsl #16
00012d18  csel     w8, wzr, w8, hi
00012d1c  str      w8, [x20, x10]
00012d20  ldr      w9, [x20, x9]
00012d24  cmp      w9, w26
00012d28  b.eq     #0x12d84
00012d2c  mov      w9, #0x90
00012d30  adrp     x1, #0x6000
00012d34  movk     w9, #0xd0, lsl #16
00012d38  adrp     x2, #0x6000
00012d3c  adrp     x3, #0x6000
00012d40  mov      w0, #3
00012d44  add      x1, x1, #0xf96
00012d48  add      x2, x2, #0xbc8
00012d4c  str      w26, [x20, x9]
00012d50  ldr      w9, [sp, #0x5c]
00012d54  add      x3, x3, #0x267
00012d58  mov      w4, w19
00012d5c  mov      w5, w21
00012d60  mov      w6, w26
00012d64  mov      w7, w11
00012d68  str      w25, [sp, #0x20]
00012d6c  str      w9, [sp, #0x18]
00012d70  str      w8, [sp, #0x10]
00012d74  str      w12, [sp, #8]
00012d78  str      w22, [sp]
00012d7c  bl       #0x1dac0
00012d80  ldp      w12, w11, [sp, #0x70]
00012d84  str      w19, [sp, #0x60]
00012d88  stp      w22, w21, [sp, #0x68]
00012d8c  cbz      w26, #0x131cc
00012d90  adrp     x1, #0x6000
00012d94  adrp     x2, #0x6000
00012d98  adrp     x3, #0x6000
00012d9c  mov      w0, #3
00012da0  add      x1, x1, #0xf96
00012da4  add      x2, x2, #0xfdc
00012da8  add      x3, x3, #0x267
00012dac  bl       #0x1dac0
00012db0  mov      w8, #0x25f1
00012db4  ldr      w10, [sp, #0x64]
00012db8  movk     w8, #0xd3be, lsl #16
00012dbc  mov      w9, #0xf8dc
00012dc0  movk     w9, #2, lsl #16
00012dc4  adrp     x19, #0xee8000
00012dc8  madd     w8, w10, w8, w9
00012dcc  mov      w10, #0x7c6f
00012dd0  movk     w10, #1, lsl #16
00012dd4  ldrb     w9, [x19, #0x994]
00012dd8  ror      w8, w8, #2
00012ddc  cmp      w8, w10
00012de0  mov      w8, #0x30
00012de4  movk     w8, #0xa0, lsl #16
00012de8  mov      w10, #0x6220
00012dec  movk     w10, #5, lsl #16
00012df0  str      xzr, [x20, x8]
00012df4  mov      w8, #0xdc00
00012df8  movk     w8, #5, lsl #16
00012dfc  csel     w8, w10, w8, lo
00012e00  cmp      w9, #1
00012e04  str      w8, [sp, #0x58]
00012e08  mov      w8, #0x38
00012e0c  movk     w8, #0xa0, lsl #16
00012e10  str      wzr, [x20, x8]
00012e14  mov      w8, #0x40
00012e18  movk     w8, #0xa0, lsl #16
00012e1c  str      xzr, [x20, x8]
00012e20  mov      w8, #0x48
00012e24  movk     w8, #0xa0, lsl #16
00012e28  str      wzr, [x20, x8]
00012e2c  b.ne     #0x131d4
00012e30  adrp     x21, #0x7000
00012e34  adrp     x22, #0x7000
00012e38  add      x21, x21, #0x6d7
00012e3c  adrp     x2, #0x6000
00012e40  add      x22, x22, #0x908
00012e44  mov      w0, #3
00012e48  mov      x1, x21
00012e4c  add      x2, x2, #0x88f
00012e50  mov      x3, x22
00012e54  bl       #0x1dac0
00012e58  bl       #0x1df30
00012e5c  adrp     x2, #0x7000
00012e60  mov      w4, w0
00012e64  mov      w0, #3
00012e68  mov      x1, x21
00012e6c  add      x2, x2, #0x101
00012e70  mov      x3, x22
00012e74  strb     wzr, [x19, #0x994]
00012e78  bl       #0x1dac0
00012e7c  b        #0x131fc
00012e80  ldr      x0, [sp, #0x90]
00012e84  mov      w1, wzr
00012e88  mov      w2, #0x100000
00012e8c  ldr      w21, [x23, #0x70]
00012e90  ldr      w19, [x23, #0x68]
00012e94  ldr      w24, [x23, #0x5c]
00012e98  bl       #0x1e060
00012e9c  mov      w8, #2
00012ea0  movk     w8, #0x1a00, lsl #16
00012ea4  cmp      w24, w8
00012ea8  b.ne     #0x13038
00012eac  mov      w21, #0x28
00012eb0  mov      w10, #0x5a
00012eb4  mov      x8, xzr
00012eb8  movk     w21, #0x50, lsl #16
00012ebc  movk     w10, #0xc0, lsl #16
00012ec0  mov      w11, #0x7ffffff8
00012ec4  add      x9, x20, x8
00012ec8  cmp      x8, x11
00012ecc  ldr      d0, [x9, x28]
00012ed0  ext      v1.8b, v0.8b, v0.8b, #4
00012ed4  zip2     v0.4h, v0.4h, v1.4h
00012ed8  str      d0, [x9, x10]
00012edc  b.eq     #0x13970
00012ee0  add      x8, x8, #8
00012ee4  cmp      x8, x26
00012ee8  b.lt     #0x12ec4
00012eec  mov      w3, #0xa0
00012ef0  add      x1, x20, x10
00012ef4  add      x0, x20, #0x400, lsl #12
00012ef8  mov      x2, x26
00012efc  movk     w3, #0x90, lsl #16
00012f00  bl       #0x1dce0
00012f04  b        #0x13870
00012f08  ldr      w19, [x23, #0x5c]
00012f0c  mov      x11, x23
00012f10  mov      w22, wzr
00012f14  mov      w8, #0xcffffff
00012f18  cmp      w19, w8
00012f1c  b.gt     #0x13120
00012f20  sub      w8, w19, #1
00012f24  cmp      w8, #5
00012f28  b.hi     #0x13370
00012f2c  adrp     x12, #0x8000
00012f30  add      x12, x12, #0x68
00012f34  adr      x9, #0x12f44
00012f38  ldrh     w10, [x12, x8, lsl #1]
00012f3c  add      x9, x9, x10, lsl #2
00012f40  br       x9
00012f44  mov      w22, #1
00012f48  b        #0x13370
00012f4c  ldr      w3, [x23, #0x5c]
00012f50  mov      x8, x23
00012f54  mov      w21, wzr
00012f58  mov      w8, #0xcffffff
00012f5c  cmp      w3, w8
00012f60  b.gt     #0x13154
00012f64  mov      w22, #0x5a
00012f68  sub      w8, w3, #1
00012f6c  movk     w22, #0xc0, lsl #16
00012f70  cmp      w8, #5
00012f74  b.hi     #0x134b0
00012f78  adrp     x11, #0x8000
00012f7c  add      x11, x11, #0x5c
00012f80  adr      x9, #0x12f90
00012f84  ldrh     w10, [x11, x8, lsl #1]
00012f88  add      x9, x9, x10, lsl #2
00012f8c  br       x9
00012f90  mov      w21, #1
00012f94  b        #0x134b0
00012f98  ldr      w19, [x23, #0x5c]
00012f9c  mov      x11, x23
00012fa0  mov      w22, wzr
00012fa4  mov      w8, #0xcffffff
00012fa8  cmp      w19, w8
00012fac  b.gt     #0x13190
00012fb0  mov      w24, #0x5a
00012fb4  sub      w8, w19, #1
00012fb8  movk     w24, #0xc0, lsl #16
00012fbc  cmp      w8, #5
00012fc0  b.hi     #0x13530
00012fc4  adrp     x12, #0x8000
00012fc8  mov      w22, #3
00012fcc  add      x12, x12, #0x50
00012fd0  adr      x9, #0x12fe0
00012fd4  ldrh     w10, [x12, x8, lsl #1]
00012fd8  add      x9, x9, x10, lsl #2
00012fdc  br       x9
00012fe0  mov      w22, #1
00012fe4  b        #0x13660
00012fe8  ldr      w8, [x23, #0x5c]
00012fec  mov      w9, #2
00012ff0  movk     w9, #0x1a00, lsl #16
00012ff4  cmp      w8, w9
00012ff8  b.ne     #0x130f8
00012ffc  mov      w10, #0x5a
00013000  mov      x8, xzr
00013004  movk     w10, #0xc0, lsl #16
00013008  mov      w11, #0x7ffffff8
0001300c  add      x9, x20, x8
00013010  cmp      x8, x11
00013014  ldr      d0, [x9, x28]
00013018  ext      v1.8b, v0.8b, v0.8b, #4
0001301c  zip2     v0.4h, v0.4h, v1.4h
00013020  str      d0, [x9, x10]
00013024  b.eq     #0x13970
00013028  add      x8, x8, #8
0001302c  cmp      x8, x26
00013030  b.lt     #0x1300c
00013034  b        #0x13118
00013038  mov      w8, #0x5a
0001303c  add      x0, x20, #0x400, lsl #12
00013040  movk     w8, #0xc0, lsl #16
00013044  mov      w2, w25
00013048  add      x1, x20, x8
0001304c  mov      w3, #0x20
00013050  mov      w5, w21
00013054  mov      w6, w19
00013058  mov      w7, w19
0001305c  bl       #0x1dcd0
00013060  mov      w21, #0x28
00013064  cmp      w0, #1
00013068  movk     w21, #0x50, lsl #16
0001306c  b.lt     #0x138d0
00013070  mov      w25, w0
00013074  mov      w16, #0x5a
00013078  mov      w17, #0x5d
0001307c  mov      w0, #0x60
00013080  mov      w1, #0x5e
00013084  mov      w2, #0x61
00013088  mov      w3, #0x5b
0001308c  mov      x8, xzr
00013090  movk     w16, #0xc0, lsl #16
00013094  movk     w17, #0xc0, lsl #16
00013098  movk     w0, #0xc0, lsl #16
0001309c  movk     w1, #0xc0, lsl #16
000130a0  movk     w2, #0xc0, lsl #16
000130a4  movk     w3, #0xc0, lsl #16
000130a8  cmp      w8, w25
000130ac  b.ge     #0x13328
000130b0  add      x9, x20, x8
000130b4  cmn      w8, #8
000130b8  add      x10, x9, x17
000130bc  add      x8, x8, #8
000130c0  ldrb     w12, [x9, x1]
000130c4  ldrb     w11, [x9, x0]
000130c8  ldrb     w13, [x9, x2]
000130cc  ldrb     w14, [x9, x17]
000130d0  ldrb     w15, [x9, x3]
000130d4  strb     w12, [x9, x3]
000130d8  ldurb    w12, [x10, #-3]
000130dc  strb     w13, [x9, x1]
000130e0  sturb    w11, [x10, #-3]
000130e4  strb     w12, [x9, x17]
000130e8  strb     w14, [x9, x0]
000130ec  strb     w15, [x9, x2]
000130f0  b.vc     #0x130a8
000130f4  b        #0x13970
000130f8  mov      w8, #0x5a
000130fc  mov      w3, #0x46
00013100  movk     w8, #0xc0, lsl #16
00013104  add      x1, x20, #0x400, lsl #12
00013108  add      x0, x20, x8
0001310c  mov      x2, x26
00013110  movk     w3, #0x10, lsl #16
00013114  bl       #0x1dce0
00013118  mov      w24, w25
0001311c  b        #0x136ac
00013120  mov      w8, #1
00013124  movk     w8, #0x1a00, lsl #16
00013128  cmp      w19, w8
0001312c  b.gt     #0x13350
00013130  mov      w8, #0xd000000
00013134  cmp      w19, w8
00013138  b.eq     #0x1314c
0001313c  mov      w8, #1
00013140  movk     w8, #0x1a00, lsl #16
00013144  cmp      w19, w8
00013148  b.ne     #0x13370
0001314c  mov      w22, #2
00013150  b        #0x13370
00013154  mov      w8, #1
00013158  movk     w8, #0x1a00, lsl #16
0001315c  cmp      w3, w8
00013160  b.gt     #0x13488
00013164  mov      w22, #0x5a
00013168  mov      w8, #0xd000000
0001316c  movk     w22, #0xc0, lsl #16
00013170  cmp      w3, w8
00013174  b.eq     #0x13188
00013178  mov      w8, #1
0001317c  movk     w8, #0x1a00, lsl #16
00013180  cmp      w3, w8
00013184  b.ne     #0x134b0
00013188  mov      w21, #2
0001318c  b        #0x134b0
00013190  mov      w8, #1
00013194  movk     w8, #0x1a00, lsl #16
00013198  cmp      w19, w8
0001319c  b.gt     #0x13508
000131a0  mov      w24, #0x5a
000131a4  mov      w8, #0xd000000
000131a8  movk     w24, #0xc0, lsl #16
000131ac  cmp      w19, w8
000131b0  b.eq     #0x131c4
000131b4  mov      w8, #1
000131b8  movk     w8, #0x1a00, lsl #16
000131bc  cmp      w19, w8
000131c0  b.ne     #0x13530
000131c4  mov      w22, #2
000131c8  b        #0x13660
000131cc  mov      x9, x23
000131d0  b        #0x132a0
000131d4  adrp     x21, #0x7000
000131d8  adrp     x22, #0x7000
000131dc  add      x21, x21, #0x6d7
000131e0  adrp     x2, #0x6000
000131e4  add      x22, x22, #0x908
000131e8  mov      w0, #5
000131ec  mov      x1, x21
000131f0  add      x2, x2, #0x61b
000131f4  mov      x3, x22
000131f8  bl       #0x1dac0
000131fc  adrp     x2, #0x5000
00013200  mov      w0, #3
00013204  mov      x1, x21
00013208  add      x2, x2, #0xf50
0001320c  mov      x3, x22
00013210  bl       #0x1dac0
00013214  ldr      w24, [sp, #0x64]
00013218  mov      w0, wzr
0001321c  mov      w1, #3
00013220  mov      w3, wzr
00013224  mov      w2, w24
00013228  bl       #0x1df00
0001322c  mov      w19, w0
00013230  bl       #0x1df10
00013234  mov      w22, w0
00013238  bl       #0x1df20
0001323c  adrp     x2, #0x6000
00013240  adrp     x3, #0x7000
00013244  adrp     x8, #0x7000
00013248  mov      w6, w0
0001324c  mov      w0, #3
00013250  mov      x1, x21
00013254  add      x2, x2, #0xe34
00013258  add      x3, x3, #0xa4c
0001325c  mov      w4, w19
00013260  mov      w5, w22
00013264  mov      w7, w24
00013268  mov      w19, #1
0001326c  add      x8, x8, #9
00013270  str      w19, [sp, #8]
00013274  str      x8, [sp]
00013278  bl       #0x1dac0
0001327c  ldr      w8, [sp, #0x58]
00013280  mov      w24, wzr
00013284  ldp      w12, w11, [sp, #0x70]
00013288  mov      x9, x23
0001328c  strb     w19, [x23, #0x74]
00013290  str      w8, [x23, #0x50]
00013294  mov      w8, #0x94
00013298  movk     w8, #0xd0, lsl #16
0001329c  strb     w19, [x20, x8]
000132a0  adrp     x8, #0xed9000
000132a4  ldr      w21, [x9, #0x78]
000132a8  ldp      w19, w22, [x9, #0x84]
000132ac  ldp      w13, w10, [x9, #0x7c]
000132b0  ldrb     w8, [x8, #0x42c]
000132b4  cbnz     w8, #0x138f8
000132b8  ldr      w8, [sp, #0x60]
000132bc  cmp      w19, w8
000132c0  b.ne     #0x13308
000132c4  ldr      w9, [sp, #0x6c]
000132c8  cmp      w22, w9
000132cc  b.ne     #0x13308
000132d0  cmp      w11, #1
000132d4  b.lt     #0x132e0
000132d8  cmp      w21, w11
000132dc  b.ne     #0x13308
000132e0  ldr      w9, [sp, #0x68]
000132e4  cmp      w9, #1
000132e8  b.lt     #0x132f8
000132ec  ldr      w9, [sp, #0x68]
000132f0  cmp      w13, w9
000132f4  b.ne     #0x13308
000132f8  cmp      w12, #1
000132fc  b.lt     #0x13698
00013300  cmp      w10, w12
00013304  b.eq     #0x13698
00013308  ldr      w10, [sp, #0x68]
0001330c  stp      w12, w8, [x23, #0x80]
00013310  ldr      w8, [sp, #0x6c]
00013314  mov      x9, x23
00013318  stp      w11, w10, [x23, #0x78]
0001331c  mov      w10, #1
00013320  stp      w8, w10, [x23, #0x88]
00013324  b        #0x13698
00013328  mov      w8, w25
0001332c  mov      w3, #0xa0
00013330  sxtw     x2, w8
00013334  add      x1, x20, x16
00013338  add      x0, x20, #0x400, lsl #12
0001333c  movk     w3, #0x90, lsl #16
00013340  bl       #0x1dce0
00013344  cmp      w25, #0
00013348  b.gt     #0x12bd8
0001334c  b        #0x138d0
00013350  mov      w8, #0x33000000
00013354  cmp      w19, w8
00013358  b.eq     #0x1336c
0001335c  mov      w8, #2
00013360  movk     w8, #0x1a00, lsl #16
00013364  cmp      w19, w8
00013368  b.ne     #0x13370
0001336c  mov      w22, #4
00013370  ldr      x0, [sp, #0x88]
00013374  mov      w1, wzr
00013378  mov      w2, #0x300000
0001337c  ldr      w21, [x11, #0x58]
00013380  bl       #0x1e060
00013384  mov      w8, #2
00013388  movk     w8, #0x1a00, lsl #16
0001338c  cmp      w19, w8
00013390  b.ne     #0x133e0
00013394  mov      w8, #0x5a
00013398  add      x0, x20, #0x400, lsl #12
0001339c  movk     w8, #0xa0, lsl #16
000133a0  mov      w2, w25
000133a4  add      x1, x20, x8
000133a8  mov      w3, w21
000133ac  bl       #0x1dcf0
000133b0  mov      w21, #0x28
000133b4  cmp      w0, #1
000133b8  movk     w21, #0x50, lsl #16
000133bc  b.lt     #0x138d0
000133c0  mov      w19, w0
000133c4  mov      w2, w0
000133c8  mov      w8, #0x5a
000133cc  ldp      x0, x3, [sp, #0x78]
000133d0  movk     w8, #0xa0, lsl #16
000133d4  add      x1, x20, x8
000133d8  bl       #0x1dce0
000133dc  b        #0x13420
000133e0  sdiv     w21, w25, w22
000133e4  mov      w8, #0x5a
000133e8  movk     w8, #0xb0, lsl #16
000133ec  add      x2, x20, #0x400, lsl #12
000133f0  add      x0, x20, x8
000133f4  mov      w1, #3
000133f8  mov      w3, w19
000133fc  mov      x4, x21
00013400  bl       #0x1dd00
00013404  sbfiz    x19, x21, #2, #0x20
00013408  cmp      x19, w19, sxtw
0001340c  b.ne     #0x13a0c
00013410  mov      w21, #0x28
00013414  cmp      w19, #1
00013418  movk     w21, #0x50, lsl #16
0001341c  b.lt     #0x138d0
00013420  mov      w8, #0x5a
00013424  mov      w1, wzr
00013428  movk     w8, #0xc0, lsl #16
0001342c  mov      w2, #0x100000
00013430  add      x21, x20, x8
00013434  mov      x0, x21
00013438  bl       #0x1e060
0001343c  adrp     x8, #0x1f000
00013440  mov      x1, x21
00013444  mov      w2, w19
00013448  mov      w21, #0x28
0001344c  movk     w21, #0x50, lsl #16
00013450  ldr      x8, [x8, #0x418]
00013454  ldr      w3, [x8]
00013458  mov      w8, #0x5a
0001345c  movk     w8, #0xb0, lsl #16
00013460  add      x0, x20, x8
00013464  adrp     x8, #0x1f000
00013468  ldr      x8, [x8, #0x420]
0001346c  ldr      w4, [x8]
00013470  bl       #0x1ded0
00013474  cmp      w0, #1
00013478  b.lt     #0x138d0
0001347c  mov      w24, w0
00013480  mov      w26, w0
00013484  b        #0x136ac
00013488  mov      w22, #0x5a
0001348c  mov      w8, #0x33000000
00013490  movk     w22, #0xc0, lsl #16
00013494  cmp      w3, w8
00013498  b.eq     #0x134ac
0001349c  mov      w8, #2
000134a0  movk     w8, #0x1a00, lsl #16
000134a4  cmp      w3, w8
000134a8  b.ne     #0x134b0
000134ac  mov      w21, #4
000134b0  sdiv     w4, w25, w21
000134b4  add      x19, x20, #0x400, lsl #12
000134b8  add      x0, x20, x22
000134bc  mov      w1, #3
000134c0  mov      x2, x19
000134c4  bl       #0x1dd00
000134c8  sbfiz    x8, x25, #2, #0x20
000134cc  cmp      x8, w8, sxtw
000134d0  b.ne     #0x13a0c
000134d4  sdiv     w21, w8, w21
000134d8  mov      w3, #0xa0
000134dc  add      x1, x20, x22
000134e0  mov      x0, x19
000134e4  movk     w3, #0x90, lsl #16
000134e8  sxtw     x2, w21
000134ec  bl       #0x1dce0
000134f0  mov      w25, w21
000134f4  cmp      w21, #0
000134f8  mov      w21, #0x28
000134fc  movk     w21, #0x50, lsl #16
00013500  b.gt     #0x136d0
00013504  b        #0x138d0
00013508  mov      w24, #0x5a
0001350c  mov      w8, #0x33000000
00013510  movk     w24, #0xc0, lsl #16
00013514  cmp      w19, w8
00013518  b.eq     #0x1352c
0001351c  mov      w8, #2
00013520  movk     w8, #0x1a00, lsl #16
00013524  cmp      w19, w8
00013528  b.ne     #0x13530
0001352c  mov      w22, #4
00013530  add      x0, x20, x24
00013534  mov      w1, wzr
00013538  mov      w2, #0x100000
0001353c  ldr      w21, [x11, #0x58]
00013540  bl       #0x1e060
00013544  mov      w8, #2
00013548  movk     w8, #0x1a00, lsl #16
0001354c  cmp      w19, w8
00013550  b.ne     #0x13670
00013554  add      x1, x20, x24
00013558  add      x0, x20, #0x400, lsl #12
0001355c  mov      w2, w25
00013560  mov      w3, w21
00013564  bl       #0x1dcf0
00013568  mov      w21, #0x28
0001356c  mov      w24, w0
00013570  movk     w21, #0x50, lsl #16
00013574  cmp      w0, #0
00013578  b.gt     #0x136a8
0001357c  b        #0x138d0
00013580  add      w9, w25, #7
00013584  cmp      w25, #0
00013588  csel     w9, w9, w25, lt
0001358c  mov      x8, xzr
00013590  movi     v0.2d, #0000000000000000
00013594  asr      w9, w9, #3
00013598  cmp      x8, x26
0001359c  b.ge     #0x135c8
000135a0  ldr      d1, [x0, x8]
000135a4  add      x8, x8, #8
000135a8  cmp      w8, w27
000135ac  sshr     v1.2s, v1.2s, #0x10
000135b0  abs      v1.2s, v1.2s
000135b4  sshll    v1.2d, v1.2s, #0
000135b8  scvtf    v1.2d, v1.2d
000135bc  fadd     v0.2d, v0.2d, v1.2d
000135c0  b.ne     #0x13598
000135c4  b        #0x13970
000135c8  ldr      q2, [sp, #0xa0]
000135cc  scvtf    d1, w9
000135d0  mov      w11, #0x3ff
000135d4  fmul     v0.2d, v0.2d, v2.2d
000135d8  dup      v1.2d, v1.d[0]
000135dc  fdiv     v0.2d, v0.2d, v1.2d
000135e0  movi     v1.2d, #0000000000000000
000135e4  fcvtzs   v0.2d, v0.2d
000135e8  xtn      v0.2s, v0.2d
000135ec  smax     v0.2s, v0.2s, v1.2s
000135f0  cmhi     v1.2s, v8.2s, v0.2s
000135f4  mov      w9, v0.s[1]
000135f8  fmov     w10, s1
000135fc  mov      w8, v1.s[1]
00013600  tst      w10, #1
00013604  fmov     w10, s0
00013608  csel     x10, x10, x11, ne
0001360c  tst      w8, #1
00013610  csel     x8, x9, x11, ne
00013614  nop      
00013618  adr      x9, #0x8118
0001361c  ldr      d0, [x9, x10, lsl #3]
00013620  ldr      d1, [x9, x8, lsl #3]
00013624  adrp     x8, #0x161000
00013628  fcvtzs   w19, d0
0001362c  fcvtzs   w21, d1
00013630  str      w19, [x8, #0x35c]
00013634  adrp     x8, #0x161000
00013638  str      w21, [x8, #0x360]
0001363c  bl       #0x1dae0
00013640  cmn      w19, w21
00013644  b.vc     #0x12ba4
00013648  b        #0x13970
0001364c  mov      w22, #3
00013650  b        #0x13370
00013654  mov      w21, #3
00013658  b        #0x134b0
0001365c  mov      w22, #4
00013660  add      x0, x20, x24
00013664  mov      w1, wzr
00013668  mov      w2, #0x100000
0001366c  bl       #0x1e060
00013670  sdiv     w21, w25, w22
00013674  add      x0, x20, x24
00013678  add      x2, x20, #0x400, lsl #12
0001367c  mov      w1, #3
00013680  mov      w3, w19
00013684  mov      x4, x21
00013688  bl       #0x1dd00
0001368c  sbfiz    x24, x21, #2, #0x20
00013690  cmp      x24, w24, sxtw
00013694  b.ne     #0x13a0c
00013698  mov      w21, #0x28
0001369c  cmp      w24, #1
000136a0  movk     w21, #0x50, lsl #16
000136a4  b.lt     #0x138d0
000136a8  mov      w26, w24
000136ac  mov      w8, #0x5a
000136b0  mov      w3, #0xa0
000136b4  movk     w8, #0xc0, lsl #16
000136b8  add      x0, x20, #0x400, lsl #12
000136bc  add      x1, x20, x8
000136c0  mov      x2, x26
000136c4  movk     w3, #0x90, lsl #16
000136c8  bl       #0x1dce0
000136cc  mov      w25, w24
000136d0  movi     v0.2d, #0000000000000000
000136d4  adrp     x0, #0x6000
000136d8  adrp     x2, #0x6000
000136dc  sub      x1, x29, #0xa0
000136e0  add      x0, x0, #0x24b
000136e4  add      x2, x2, #0xc4d
000136e8  stp      q0, q0, [x29, #-0x40]
000136ec  stp      q0, q0, [x29, #-0x60]
000136f0  stp      q0, q0, [x29, #-0x80]
000136f4  stp      q0, q0, [x29, #-0xa0]
000136f8  bl       #0x1dc90
000136fc  sub      x0, x29, #0xa0
00013700  bl       #0x1dca0
00013704  mov      w19, w0
00013708  adrp     x0, #0x5000
0001370c  adrp     x2, #0x6000
00013710  sub      x1, x29, #0xa0
00013714  add      x0, x0, #0xec7
00013718  add      x2, x2, #0x342
0001371c  bl       #0x1dc90
00013720  cmp      w19, #1
00013724  b.ne     #0x13870
00013728  sub      x0, x29, #0xa0
0001372c  bl       #0x1dca0
00013730  tst      w25, #7
00013734  b.ne     #0x13870
00013738  mov      w8, #0xf360
0001373c  cmp      w0, #0
00013740  movk     w8, #0x7fc8, lsl #16
00013744  csel     w8, w8, w0, eq
00013748  cmp      w25, #8
0001374c  b.lt     #0x13870
00013750  sxtw     x8, w8
00013754  lsr      w9, w25, #3
00013758  cmp      w25, #0x20
0001375c  b.hs     #0x13768
00013760  mov      x10, xzr
00013764  b        #0x13828
00013768  and      x10, x9, #0x1ffffffc
0001376c  add      x11, x20, #0x400, lsl #12
00013770  movi     v7.2d, #0xffffffffffffffff
00013774  mov      x12, x10
00013778  ld2      {v0.4s, v1.4s}, [x11]
0001377c  subs     x12, x12, #4
00013780  sshll    v3.2d, v0.2s, #0
00013784  sshll    v4.2d, v1.2s, #0
00013788  sshll2   v2.2d, v0.4s, #0
0001378c  sshll2   v5.2d, v1.4s, #0
00013790  cmgt     v6.4s, v0.4s, v7.4s
00013794  fmov     x15, d3
00013798  mov      x14, v3.d[1]
0001379c  fmov     x13, d2
000137a0  fmov     x17, d4
000137a4  mul      x15, x8, x15
000137a8  fmov     x1, d5
000137ac  mov      x16, v4.d[1]
000137b0  mul      x13, x8, x13
000137b4  mov      x0, v2.d[1]
000137b8  mul      x14, x8, x14
000137bc  mul      x17, x8, x17
000137c0  fmov     d2, x15
000137c4  mul      x15, x8, x1
000137c8  mov      x2, v5.d[1]
000137cc  fmov     d3, x13
000137d0  mul      x13, x8, x16
000137d4  mul      x16, x8, x0
000137d8  fmov     d4, x17
000137dc  mov      v2.d[1], x14
000137e0  fmov     d5, x15
000137e4  mul      x14, x8, x2
000137e8  mov      v4.d[1], x13
000137ec  mov      v3.d[1], x16
000137f0  shrn     v2.2s, v2.2d, #0x1f
000137f4  mov      v5.d[1], x14
000137f8  shrn     v4.2s, v4.2d, #0x1f
000137fc  shrn2    v2.4s, v3.2d, #0x1f
00013800  cmgt     v3.4s, v1.4s, v7.4s
00013804  shrn2    v4.4s, v5.2d, #0x1f
00013808  mov      v5.16b, v6.16b
0001380c  mov      v6.16b, v3.16b
00013810  bsl      v5.16b, v2.16b, v0.16b
00013814  bsl      v6.16b, v4.16b, v1.16b
00013818  st2      {v5.4s, v6.4s}, [x11], #32
0001381c  b.ne     #0x13778
00013820  cmp      x10, x9
00013824  b.eq     #0x13870
00013828  mov      w12, #4
0001382c  add      x11, x20, x10, lsl #3
00013830  movk     w12, #0x40, lsl #16
00013834  sub      x9, x9, x10
00013838  add      x11, x11, x12
0001383c  ldpsw    x10, x12, [x11, #-4]
00013840  mul      x13, x10, x8
00013844  cmp      w10, #0
00013848  mul      x14, x12, x8
0001384c  lsr      x13, x13, #0x1f
00013850  lsr      x14, x14, #0x1f
00013854  csel     w10, w13, w10, ge
00013858  cmp      w12, #0
0001385c  csel     w12, w14, w12, ge
00013860  subs     x9, x9, #1
00013864  stp      w10, w12, [x11, #-4]
00013868  add      x11, x11, #8
0001386c  b.ne     #0x1383c
00013870  mov      w19, #0x48
00013874  add      x3, x20, #0x400, lsl #12
00013878  movk     w19, #0xa0, lsl #16
0001387c  ldur     x0, [x29, #-0xa8]
00013880  mov      w1, #0x400000
00013884  mov      w4, w25
00013888  ldr      w2, [x20, x19]
0001388c  bl       #0x1dc10
00013890  ldr      w8, [x20, x19]
00013894  adds     w8, w8, w25
00013898  b.vs     #0x13970
0001389c  mov      w9, #0x40
000138a0  cmp      w8, #0x400, lsl #12
000138a4  movk     w9, #0xa0, lsl #16
000138a8  str      w8, [x20, x19]
000138ac  b.lt     #0x138c0
000138b0  adds     w8, w8, #0x400, lsl #12
000138b4  b.vs     #0x13970
000138b8  and      w8, w8, #0x3fffff
000138bc  str      w8, [x20, x19]
000138c0  ldr      x8, [x20, x9]
000138c4  adds     x8, x8, w25, sxtw
000138c8  b.hs     #0x13970
000138cc  str      x8, [x20, x9]
000138d0  ldrb     w8, [x20, x21]
000138d4  cbz      w8, #0x13974
000138d8  mov      w8, #0x29
000138dc  mov      w24, #0x98
000138e0  movk     w8, #0x50, lsl #16
000138e4  movk     w24, #0xd0, lsl #16
000138e8  mov      x11, x23
000138ec  ldrb     w8, [x20, x8]
000138f0  cbnz     w8, #0x128b0
000138f4  b        #0x139d4
000138f8  ldp      w4, w8, [sp, #0x60]
000138fc  adrp     x1, #0x6000
00013900  adrp     x2, #0x6000
00013904  adrp     x3, #0x6000
00013908  mov      w0, #4
0001390c  add      x1, x1, #0xf96
00013910  add      x2, x2, #0xa3f
00013914  str      w8, [sp, #0x48]
00013918  ldr      w8, [sp, #0x5c]
0001391c  add      x3, x3, #0x267
00013920  mov      w5, w19
00013924  mov      w7, w22
00013928  str      w26, [sp, #0x50]
0001392c  str      w8, [sp, #0x30]
00013930  mov      w26, w13
00013934  ldp      w8, w6, [sp, #0x68]
00013938  str      w24, [sp, #0x40]
0001393c  str      w25, [sp, #0x38]
00013940  mov      w25, w10
00013944  str      w10, [sp, #0x28]
00013948  str      w12, [sp, #0x20]
0001394c  str      w13, [sp, #0x18]
00013950  str      w8, [sp, #0x10]
00013954  str      w21, [sp, #8]
00013958  str      w11, [sp]
0001395c  bl       #0x1dac0
00013960  ldp      w12, w11, [sp, #0x70]
00013964  mov      w13, w26
00013968  mov      w10, w25
0001396c  b        #0x132b8
00013970  bl       #0x1daf0
00013974  adrp     x1, #0x6000
00013978  adrp     x2, #0x6000
0001397c  adrp     x3, #0x7000
00013980  add      x1, x1, #0xf96
00013984  add      x2, x2, #0x6a9
00013988  add      x3, x3, #0x3bf
0001398c  mov      w0, #3
00013990  bl       #0x1dac0
00013994  ldr      x8, [sp, #0x98]
00013998  ldr      x8, [x8, #0x28]
0001399c  ldur     x9, [x29, #-0x20]
000139a0  cmp      x8, x9
000139a4  b.ne     #0x13a10
000139a8  ldp      x20, x19, [sp, #0x1b0]
000139ac  mov      x0, xzr
000139b0  ldp      x22, x21, [sp, #0x1a0]
000139b4  ldp      x24, x23, [sp, #0x190]
000139b8  ldp      x26, x25, [sp, #0x180]
000139bc  ldp      x28, x27, [sp, #0x170]
000139c0  ldp      x29, x30, [sp, #0x160]
000139c4  ldr      d8, [sp, #0x150]
000139c8  add      sp, sp, #0x1c0
000139cc  ret      
000139d0  bl       #0x1dba0
000139d4  mov      w8, #0x80
000139d8  adrp     x1, #0x6000
000139dc  adrp     x2, #0x7000
000139e0  adrp     x3, #0x7000
000139e4  movk     w8, #0xd0, lsl #16
000139e8  add      x1, x1, #0xf96
000139ec  add      x2, x2, #0xc80
000139f0  add      x3, x3, #0x3bf
000139f4  mov      w0, #3
000139f8  mov      w9, #1
000139fc  str      w9, [x20, x8]
00013a00  bl       #0x1dac0
00013a04  mov      x0, xzr
00013a08  bl       #0x1dcb0
00013a0c  bl       #0x1db90
00013a10  bl       #0x1e020
00013a14  stp      x29, x30, [sp, #-0x10]!
00013a18  mov      x29, sp
00013a1c  adrp     x1, #0x6000
00013a20  adrp     x2, #0x6000
00013a24  adrp     x3, #0x7000
00013a28  add      x1, x1, #0xf96
00013a2c  add      x2, x2, #0x33f
00013a30  add      x3, x3, #0x792
00013a34  mov      w0, #3
00013a38  bl       #0x1dac0
00013a3c  mov      w8, #0x9c
00013a40  adrp     x10, #0x161000
00013a44  movk     w8, #0xd0, lsl #16
00013a48  mov      w9, #1
00013a4c  add      x10, x10, #0x368
00013a50  strb     w9, [x10, x8]
00013a54  ldp      x29, x30, [sp], #0x10
00013a58  ret      
00013a5c  stp      x29, x30, [sp, #-0x30]!
00013a60  str      x21, [sp, #0x10]
00013a64  mov      x29, sp
00013a68  stp      x20, x19, [sp, #0x20]
00013a6c  mov      w21, #0x18
00013a70  adrp     x20, #0x161000
00013a74  movk     w21, #0x50, lsl #16
00013a78  add      x20, x20, #0x368
00013a7c  mov      w19, w1
00013a80  mov      x3, x0
00013a84  mov      x0, x20
00013a88  mov      w1, #0x400000
00013a8c  ldr      w2, [x20, x21]
00013a90  mov      w4, w19
00013a94  bl       #0x1dc10
00013a98  ldr      w8, [x20, x21]
00013a9c  adds     w8, w8, w19
00013aa0  b.vs     #0x13b0c
00013aa4  mov      w9, #0x18
00013aa8  cmp      w8, #0x400, lsl #12
00013aac  movk     w9, #0x50, lsl #16
00013ab0  str      w8, [x20, x9]
00013ab4  b.lt     #0x13ad0
00013ab8  adds     w8, w8, #0x400, lsl #12
00013abc  b.vs     #0x13b0c
00013ac0  mov      w9, #0x18
00013ac4  and      w8, w8, #0x3fffff
00013ac8  movk     w9, #0x50, lsl #16
00013acc  str      w8, [x20, x9]
00013ad0  mov      w8, #0x10
00013ad4  movk     w8, #0x50, lsl #16
00013ad8  ldr      x8, [x20, x8]
00013adc  adds     x8, x8, w19, sxtw
00013ae0  b.hs     #0x13b0c
00013ae4  adrp     x10, #0x1f000
00013ae8  mov      w9, #0x10
00013aec  movk     w9, #0x50, lsl #16
00013af0  ldr      x10, [x10, #0x3d0]
00013af4  str      x8, [x20, x9]
00013af8  ldr      x21, [sp, #0x10]
00013afc  str      w19, [x10, #0x64]
00013b00  ldp      x20, x19, [sp, #0x20]
00013b04  ldp      x29, x30, [sp], #0x30
00013b08  ret      
00013b0c  bl       #0x1daf0
00013b10  sub      sp, sp, #0x60
00013b14  stp      x29, x30, [sp, #0x40]
00013b18  add      x29, sp, #0x40
00013b1c  str      x19, [sp, #0x50]
00013b20  adrp     x12, #0x1f000
00013b24  mov      w10, wzr
00013b28  mov      w14, #4
00013b2c  mov      w16, #0xcffffff
00013b30  ldr      x12, [x12, #0x3d0]
00013b34  ldp      w8, w15, [x12, #0x58]
00013b38  ldp      w6, w13, [x12, #0x50]
00013b3c  ldr      w11, [x12, #0x10]
00013b40  ldp      w9, w12, [x12, #0x60]
00013b44  sxtw     x6, w6
00013b48  cmp      w15, w16
00013b4c  b.gt     #0x13b7c
00013b50  sub      w16, w15, #1
00013b54  cmp      w16, #5
00013b58  b.hi     #0x13bd8
00013b5c  nop      
00013b60  adr      x10, #0x8074
00013b64  adr      x17, #0x13b74
00013b68  ldrb     w1, [x10, x16]
00013b6c  add      x17, x17, x1, lsl #2
00013b70  br       x17
00013b74  mov      w14, #1
00013b78  b        #0x13bd4
00013b7c  mov      w16, #1
00013b80  movk     w16, #0x1a00, lsl #16
00013b84  cmp      w15, w16
00013b88  b.gt     #0x13bb0
00013b8c  mov      w14, #0xd000000
00013b90  cmp      w15, w14
00013b94  b.eq     #0x13ba8
00013b98  mov      w14, #1
00013b9c  movk     w14, #0x1a00, lsl #16
00013ba0  cmp      w15, w14
00013ba4  b.ne     #0x13bd8
00013ba8  mov      w14, #2
00013bac  b        #0x13bd4
00013bb0  mov      w16, #2
00013bb4  movk     w16, #0x1a00, lsl #16
00013bb8  cmp      w15, w16
00013bbc  b.eq     #0x13bd4
00013bc0  mov      w16, #0x33000000
00013bc4  cmp      w15, w16
00013bc8  b.eq     #0x13bd4
00013bcc  b        #0x13bd8
00013bd0  mov      w14, #3
00013bd4  mov      w10, w14
00013bd8  mov      x5, xzr
00013bdc  mov      w14, #0xcffffff
00013be0  cmp      w13, w14
00013be4  b.gt     #0x13c14
00013be8  sub      w13, w13, #1
00013bec  cmp      w13, #5
00013bf0  b.hi     #0x13c68
00013bf4  adrp     x14, #0x8000
00013bf8  add      x14, x14, #0x7a
00013bfc  adr      x16, #0x13c0c
00013c00  ldrb     w17, [x14, x13]
00013c04  add      x16, x16, x17, lsl #2
00013c08  br       x16
00013c0c  mov      w5, #1
00013c10  b        #0x13c68
00013c14  mov      w14, #1
00013c18  movk     w14, #0x1a00, lsl #16
00013c1c  cmp      w13, w14
00013c20  b.gt     #0x13c48
00013c24  mov      w14, #0xd000000
00013c28  cmp      w13, w14
00013c2c  b.eq     #0x13c40
00013c30  mov      w14, #1
00013c34  movk     w14, #0x1a00, lsl #16
00013c38  cmp      w13, w14
00013c3c  b.ne     #0x13c68
00013c40  mov      w5, #2
00013c44  b        #0x13c68
00013c48  mov      w14, #0x33000000
00013c4c  cmp      w13, w14
00013c50  b.eq     #0x13c64
00013c54  mov      w14, #2
00013c58  movk     w14, #0x1a00, lsl #16
00013c5c  cmp      w13, w14
00013c60  b.ne     #0x13c68
00013c64  mov      w5, #4
00013c68  mov      w13, #0x10
00013c6c  mov      w16, #0x500000
00013c70  movk     w13, #0x50, lsl #16
00013c74  adrp     x14, #0x161000
00013c78  add      x14, x14, #0x368
00013c7c  ldr      x13, [x14, x13]
00013c80  ldr      x16, [x14, x16]
00013c84  subs     x13, x13, x16
00013c88  b.lo     #0x13df0
00013c8c  mov      w16, #0x40
00013c90  mov      w17, #0x30
00013c94  movk     w16, #0xa0, lsl #16
00013c98  movk     w17, #0xa0, lsl #16
00013c9c  ldr      x16, [x14, x16]
00013ca0  ldr      x14, [x14, x17]
00013ca4  subs     x14, x16, x14
00013ca8  b.lo     #0x13df0
00013cac  sub      w16, w11, #1
00013cb0  cmp      w16, #7
00013cb4  b.hi     #0x13d60
00013cb8  adrp     x17, #0x8000
00013cbc  add      x17, x17, #0x80
00013cc0  adr      x1, #0x13cd0
00013cc4  ldrb     w2, [x17, x16]
00013cc8  add      x1, x1, x2, lsl #2
00013ccc  br       x1
00013cd0  mul      x15, x6, x5
00013cd4  mov      w17, w0
00013cd8  lsl      x16, x15, #1
00013cdc  mul      x15, x16, x17
00013ce0  smulh    x16, x16, x17
00013ce4  cmp      x16, x15, asr #63
00013ce8  b.ne     #0x13dec
00013cec  umull    x16, w10, w8
00013cf0  tst      x16, #-0x100000000
00013cf4  b.ne     #0x13dec
00013cf8  umull    x16, w16, w9
00013cfc  tst      x16, #-0x100000000
00013d00  b.ne     #0x13dec
00013d04  mov      w16, w16
00013d08  sdiv     x19, x15, x16
00013d0c  b        #0x13d6c
00013d10  mul      x16, x6, x5
00013d14  mov      w1, w0
00013d18  lsl      x17, x16, #1
00013d1c  mul      x16, x17, x1
00013d20  smulh    x17, x17, x1
00013d24  mov      w1, #2
00013d28  movk     w1, #0x1a00, lsl #16
00013d2c  cmp      x17, x16, asr #63
00013d30  cset     w17, ne
00013d34  cmp      w15, w1
00013d38  cbnz     w17, #0x13dec
00013d3c  umull    x15, w10, w8
00013d40  tst      x15, #-0x100000000
00013d44  b.ne     #0x13dec
00013d48  umull    x15, w15, w9
00013d4c  tst      x15, #-0x100000000
00013d50  b.ne     #0x13dec
00013d54  mov      w15, w15
00013d58  sdiv     x19, x16, x15
00013d5c  b        #0x13d6c
00013d60  mov      w19, #1
00013d64  b        #0x13d6c
00013d68  mov      w19, w0
00013d6c  adrp     x15, #0xed9000
00013d70  ldrb     w15, [x15, #0x429]
00013d74  cbz      w15, #0x13dd0
00013d78  cmp      w11, #9
00013d7c  b.hs     #0x13df4
00013d80  adrp     x15, #0x1f000
00013d84  adrp     x1, #0x6000
00013d88  adrp     x2, #0x6000
00013d8c  adrp     x3, #0x6000
00013d90  add      x1, x1, #0xf96
00013d94  add      x2, x2, #0x517
00013d98  ldr      x15, [x15, #0x3c8]
00013d9c  str      w0, [sp, #0x20]
00013da0  add      x3, x3, #0xfc5
00013da4  mov      w0, #3
00013da8  ldr      x4, [x15, x11, lsl #3]
00013dac  mov      w7, #2
00013db0  str      w14, [sp, #0x38]
00013db4  str      w13, [sp, #0x30]
00013db8  str      w12, [sp, #0x18]
00013dbc  str      w9, [sp, #0x10]
00013dc0  str      w19, [sp, #0x28]
00013dc4  str      w8, [sp, #8]
00013dc8  str      w10, [sp]
00013dcc  bl       #0x1dac0
00013dd0  ldp      x29, x30, [sp, #0x40]
00013dd4  mov      w0, w19
00013dd8  ldr      x19, [sp, #0x50]
00013ddc  add      sp, sp, #0x60
00013de0  ret      
00013de4  mov      w5, #3
00013de8  b        #0x13c68
00013dec  bl       #0x1db90
00013df0  bl       #0x1dba0
00013df4  mov      w0, #0x12
00013df8  bl       #0x1dfe0
00013dfc  stp      x29, x30, [sp, #-0x10]!
00013e00  mov      x29, sp
00013e04  mov      w8, #0x10
00013e08  mov      w9, #0x500000
00013e0c  movk     w8, #0x50, lsl #16
00013e10  adrp     x10, #0x161000
00013e14  add      x10, x10, #0x368
00013e18  ldr      x8, [x10, x8]
00013e1c  ldr      x9, [x10, x9]
00013e20  subs     x0, x8, x9
00013e24  b.lo     #0x13e30
00013e28  ldp      x29, x30, [sp], #0x10
00013e2c  ret      
00013e30  bl       #0x1dba0
00013e34  stp      x29, x30, [sp, #-0x10]!
00013e38  mov      x29, sp
00013e3c  mov      w8, #0x40
00013e40  mov      w9, #0x30
00013e44  movk     w8, #0xa0, lsl #16
00013e48  movk     w9, #0xa0, lsl #16
00013e4c  adrp     x10, #0x161000
00013e50  add      x10, x10, #0x368
00013e54  ldr      x8, [x10, x8]
00013e58  ldr      x9, [x10, x9]
00013e5c  subs     x0, x8, x9
00013e60  b.lo     #0x13e6c
00013e64  ldp      x29, x30, [sp], #0x10
00013e68  ret      
00013e6c  bl       #0x1dba0
00013e70  stp      x29, x30, [sp, #-0x40]!
00013e74  str      x23, [sp, #0x10]
00013e78  mov      x29, sp
00013e7c  stp      x22, x21, [sp, #0x20]
00013e80  stp      x20, x19, [sp, #0x30]
00013e84  mov      w8, #0x40
00013e88  mov      w9, #0x30
00013e8c  movk     w8, #0xa0, lsl #16
00013e90  movk     w9, #0xa0, lsl #16
00013e94  adrp     x22, #0x161000
00013e98  add      x22, x22, #0x368
00013e9c  ldr      x8, [x22, x8]
00013ea0  ldr      x9, [x22, x9]
00013ea4  subs     x8, x8, x9
00013ea8  b.lo     #0x13fc4
00013eac  mov      w19, w1
00013eb0  sxtw     x21, w19
00013eb4  cmp      x8, x21
00013eb8  b.hs     #0x13ec4
00013ebc  mov      w19, wzr
00013ec0  b        #0x13fa8
00013ec4  mov      w23, #0x38
00013ec8  mov      x20, x0
00013ecc  movk     w23, #0xa0, lsl #16
00013ed0  add      x8, x22, #0x500, lsl #12
00013ed4  add      x0, x8, #0x2a
00013ed8  mov      w1, #0x400000
00013edc  mov      x3, x20
00013ee0  mov      w4, w19
00013ee4  ldr      w2, [x22, x23]
00013ee8  bl       #0x1dc40
00013eec  ldr      w8, [x22, x23]
00013ef0  adds     w8, w8, w19
00013ef4  b.vs     #0x13fc0
00013ef8  mov      w9, #0x38
00013efc  cmp      w8, #0x400, lsl #12
00013f00  movk     w9, #0xa0, lsl #16
00013f04  str      w8, [x22, x9]
00013f08  b.lt     #0x13f24
00013f0c  adds     w8, w8, #0x400, lsl #12
00013f10  b.vs     #0x13fc0
00013f14  mov      w9, #0x38
00013f18  and      w8, w8, #0x3fffff
00013f1c  movk     w9, #0xa0, lsl #16
00013f20  str      w8, [x22, x9]
00013f24  mov      w8, #0x30
00013f28  movk     w8, #0xa0, lsl #16
00013f2c  ldr      x8, [x22, x8]
00013f30  adds     x8, x8, x21
00013f34  b.hs     #0x13fc0
00013f38  mov      w9, #0x74
00013f3c  mov      w10, #0x30
00013f40  movk     w9, #0xd0, lsl #16
00013f44  movk     w10, #0xa0, lsl #16
00013f48  ldrb     w9, [x22, x9]
00013f4c  str      x8, [x22, x10]
00013f50  cbz      w9, #0x13fa8
00013f54  mov      w8, #0x78
00013f58  movk     w8, #0xd0, lsl #16
00013f5c  ldr      w8, [x22, x8]
00013f60  adds     w8, w8, #1
00013f64  b.vs     #0x13fc0
00013f68  mov      w9, #0x7c
00013f6c  mov      w10, #0x78
00013f70  movk     w9, #0xd0, lsl #16
00013f74  movk     w10, #0xd0, lsl #16
00013f78  ldr      w9, [x22, x9]
00013f7c  str      w8, [x22, x10]
00013f80  cmp      w8, w9
00013f84  b.ge     #0x13f9c
00013f88  mov      x0, x20
00013f8c  mov      w1, wzr
00013f90  mov      x2, x21
00013f94  bl       #0x1e060
00013f98  b        #0x13fa8
00013f9c  mov      w8, #0x74
00013fa0  movk     w8, #0xd0, lsl #16
00013fa4  strb     wzr, [x22, x8]
00013fa8  mov      w0, w19
00013fac  ldr      x23, [sp, #0x10]
00013fb0  ldp      x20, x19, [sp, #0x30]
00013fb4  ldp      x22, x21, [sp, #0x20]
00013fb8  ldp      x29, x30, [sp], #0x40
00013fbc  ret      
00013fc0  bl       #0x1daf0
00013fc4  bl       #0x1dba0
00013fc8  stp      x29, x30, [sp, #-0x10]!
00013fcc  mov      x29, sp
00013fd0  adrp     x8, #0x161000
00013fd4  add      x8, x8, #0x368
00013fd8  cbz      w3, #0x14018
00013fdc  mov      w9, wzr
00013fe0  mov      w10, #0xcffffff
00013fe4  cmp      w1, w10
00013fe8  b.gt     #0x14020
00013fec  sub      w10, w1, #1
00013ff0  cmp      w10, #5
00013ff4  b.hi     #0x14074
00013ff8  nop      
00013ffc  adr      x9, #0x8088
00014000  adr      x11, #0x14010
00014004  ldrb     w12, [x9, x10]
00014008  add      x11, x11, x12, lsl #2
0001400c  br       x11
00014010  mov      w9, #1
00014014  b        #0x14074
00014018  mov      w0, #2
0001401c  b        #0x140b8
00014020  mov      w10, #1
00014024  movk     w10, #0x1a00, lsl #16
00014028  cmp      w1, w10
0001402c  b.gt     #0x14054
00014030  mov      w10, #0xd000000
00014034  cmp      w1, w10
00014038  b.eq     #0x1404c
0001403c  mov      w10, #1
00014040  movk     w10, #0x1a00, lsl #16
00014044  cmp      w1, w10
00014048  b.ne     #0x14074
0001404c  mov      w9, #2
00014050  b        #0x14074
00014054  mov      w10, #2
00014058  movk     w10, #0x1a00, lsl #16
0001405c  cmp      w1, w10
00014060  b.eq     #0x140d4
00014064  mov      w10, #0x33000000
00014068  cmp      w1, w10
0001406c  b.ne     #0x14074
00014070  mov      w9, #4
00014074  umull    x9, w0, w9
00014078  tst      x9, #-0x100000000
0001407c  b.ne     #0x140dc
00014080  umull    x9, w9, w2
00014084  tst      x9, #-0x100000000
00014088  b.ne     #0x140dc
0001408c  adrp     x10, #0x7000
00014090  ucvtf    d0, w9
00014094  ldr      d1, [x10, #0xf10]
00014098  mov      w10, #0x84
0001409c  movk     w10, #0xd0, lsl #16
000140a0  fmul     d0, d0, d1
000140a4  ldr      w10, [x8, x10]
000140a8  fcvtzu   w9, d0
000140ac  udiv     w9, w9, w3
000140b0  cmp      w10, w9
000140b4  csel     w0, w10, w9, hi
000140b8  mov      w9, #0x84
000140bc  movk     w9, #0xd0, lsl #16
000140c0  str      w0, [x8, x9]
000140c4  ldp      x29, x30, [sp], #0x10
000140c8  ret      
000140cc  mov      w9, #3
000140d0  b        #0x14074
000140d4  mov      w0, #1
000140d8  b        #0x140b8
000140dc  bl       #0x1db90
000140e0  mov      w8, #0x94
000140e4  adrp     x9, #0x161000
000140e8  movk     w8, #0xd0, lsl #16
000140ec  add      x9, x9, #0x368
000140f0  ldrb     w0, [x9, x8]
000140f4  ret      
000140f8  mov      w8, #0x94
000140fc  adrp     x9, #0x161000
00014100  movk     w8, #0xd0, lsl #16
00014104  add      x9, x9, #0x368
00014108  strb     w0, [x9, x8]
0001410c  ret      
00014110  stp      x29, x30, [sp, #-0x50]!
00014114  stp      x26, x25, [sp, #0x10]
00014118  mov      x29, sp
0001411c  stp      x24, x23, [sp, #0x20]
00014120  stp      x22, x21, [sp, #0x30]
00014124  stp      x20, x19, [sp, #0x40]
00014128  mov      x19, x6
0001412c  mov      x22, x3
00014130  mov      w23, w2
00014134  mov      w24, w1
00014138  mov      w25, w0
0001413c  adrp     x1, #0x7000
00014140  adrp     x2, #0x7000
00014144  adrp     x3, #0x6000
00014148  mov      w6, #2
0001414c  mov      x20, x5
00014150  mov      x21, x4
00014154  add      x1, x1, #0x3d2
00014158  add      x2, x2, #0x24c
0001415c  add      x3, x3, #0x18b
00014160  mov      w0, #3
00014164  mov      w4, w25
00014168  mov      w5, w24
0001416c  movk     w6, #0x1a00, lsl #16
00014170  mov      w7, w23
00014174  mov      w26, #2
00014178  movk     w26, #0x1a00, lsl #16
0001417c  bl       #0x1dac0
00014180  bl       #0x1dd20
00014184  mov      w0, w25
00014188  mov      w1, w24
0001418c  mov      w2, w23
00014190  mov      x3, x22
00014194  mov      x4, x21
00014198  mov      x5, x20
0001419c  mov      x6, x19
000141a0  bl       #0x1db50
000141a4  mov      w23, w0
000141a8  cmp      w24, w26
000141ac  b.ne     #0x141b8
000141b0  adrp     x8, #0xe61000
000141b4  str      wzr, [x8, #0x408]
000141b8  adrp     x1, #0x7000
000141bc  adrp     x2, #0x6000
000141c0  adrp     x3, #0x6000
000141c4  ldr      w4, [x22]
000141c8  ldr      w5, [x21]
000141cc  add      x1, x1, #0x3d2
000141d0  ldr      w6, [x20]
000141d4  add      x2, x2, #0xeef
000141d8  ldr      w7, [x19]
000141dc  add      x3, x3, #0x18b
000141e0  mov      w0, #3
000141e4  bl       #0x1dac0
000141e8  and      w0, w23, #1
000141ec  ldp      x20, x19, [sp, #0x40]
000141f0  ldp      x22, x21, [sp, #0x30]
000141f4  ldp      x24, x23, [sp, #0x20]
000141f8  ldp      x26, x25, [sp, #0x10]
000141fc  ldp      x29, x30, [sp], #0x50
00014200  ret      
00014204  sub      sp, sp, #0x90
00014208  stp      x29, x30, [sp, #0x30]
0001420c  add      x29, sp, #0x30
00014210  stp      x28, x27, [sp, #0x40]
00014214  stp      x26, x25, [sp, #0x50]
00014218  stp      x24, x23, [sp, #0x60]
0001421c  stp      x22, x21, [sp, #0x70]
00014220  stp      x20, x19, [sp, #0x80]
00014224  adrp     x28, #0x1f000
00014228  adrp     x8, #0xe61000
0001422c  mov      w9, #1
00014230  adrp     x10, #0xe61000
00014234  mov      x21, x7
00014238  mov      w24, w3
0001423c  ldr      x28, [x28, #0x3d0]
00014240  mov      w26, w2
00014244  mov      w27, w1
00014248  mov      w25, w0
0001424c  mov      w12, #2
00014250  adrp     x1, #0x7000
00014254  ldp      w7, w11, [x28, #0xa4]
00014258  adrp     x2, #0x7000
0001425c  adrp     x3, #0x7000
00014260  mov      x20, x6
00014264  mov      w23, w5
00014268  mov      w19, w4
0001426c  ldr      x22, [x29, #0x60]
00014270  movk     w12, #0x1a00, lsl #16
00014274  strb     w9, [x8, #0x410]
00014278  str      wzr, [x10, #0x40c]
0001427c  add      x1, x1, #0x3d2
00014280  str      w5, [sp, #0x20]
00014284  add      x2, x2, #0x15b
00014288  add      x3, x3, #0x959
0001428c  mov      w0, #3
00014290  mov      w4, w25
00014294  mov      w5, w27
00014298  mov      w6, w26
0001429c  str      w11, [sp]
000142a0  str      w12, [sp, #0x18]
000142a4  str      w19, [sp, #0x10]
000142a8  str      w24, [sp, #8]
000142ac  bl       #0x1dac0
000142b0  bl       #0x1dd20
000142b4  cmp      w25, #3
000142b8  b.eq     #0x142dc
000142bc  cmp      w25, #4
000142c0  stp      w27, w26, [x28, #0xa4]
000142c4  b.hi     #0x143b4
000142c8  mov      w8, #1
000142cc  mov      w9, #0x16
000142d0  lsl      w8, w8, w25
000142d4  tst      w8, w9
000142d8  b.eq     #0x143b4
000142dc  mov      w10, #8
000142e0  adrp     x8, #0x161000
000142e4  mov      w9, #0x500000
000142e8  movk     w10, #0x50, lsl #16
000142ec  add      x8, x8, #0x368
000142f0  mov      w11, #0x10
000142f4  movk     w11, #0x50, lsl #16
000142f8  str      xzr, [x8, x9]
000142fc  mov      w9, #0x18
00014300  str      wzr, [x8, x10]
00014304  mov      w10, #0x30
00014308  movk     w9, #0x50, lsl #16
0001430c  movk     w10, #0xa0, lsl #16
00014310  str      xzr, [x8, x11]
00014314  mov      w11, #0x38
00014318  movk     w11, #0xa0, lsl #16
0001431c  str      wzr, [x8, x9]
00014320  mov      w9, #0x40
00014324  str      xzr, [x8, x10]
00014328  mov      w10, #0x48
0001432c  movk     w9, #0xa0, lsl #16
00014330  movk     w10, #0xa0, lsl #16
00014334  str      wzr, [x8, x11]
00014338  str      xzr, [x8, x9]
0001433c  str      wzr, [x8, x10]
00014340  str      wzr, [x20]
00014344  str      wzr, [x21]
00014348  str      wzr, [x22]
0001434c  adrp     x8, #0xed9000
00014350  ldrb     w8, [x8, #0x428]
00014354  cbz      w8, #0x14360
00014358  ldr      w0, [x20]
0001435c  bl       #0x1dd40
00014360  mov      w8, #2
00014364  movk     w8, #0x1a00, lsl #16
00014368  cmp      w19, w8
0001436c  b.ne     #0x14378
00014370  adrp     x8, #0xe61000
00014374  str      wzr, [x8, #0x408]
00014378  ldp      x20, x19, [sp, #0x80]
0001437c  adrp     x1, #0x7000
00014380  adrp     x2, #0x7000
00014384  ldp      x22, x21, [sp, #0x70]
00014388  adrp     x3, #0x7000
0001438c  add      x1, x1, #0x3d2
00014390  ldp      x24, x23, [sp, #0x60]
00014394  add      x2, x2, #0x835
00014398  add      x3, x3, #0x959
0001439c  ldp      x26, x25, [sp, #0x50]
000143a0  mov      w0, #3
000143a4  ldp      x28, x27, [sp, #0x40]
000143a8  ldp      x29, x30, [sp, #0x30]
000143ac  add      sp, sp, #0x90
000143b0  b        #0x1dac0
000143b4  mov      w0, w24
000143b8  mov      w1, w19
000143bc  mov      w2, w23
000143c0  mov      x3, x20
000143c4  mov      x4, x21
000143c8  mov      x5, x22
000143cc  bl       #0x1db70
000143d0  b        #0x1434c
000143d4  stp      x29, x30, [sp, #-0x20]!
000143d8  str      x19, [sp, #0x10]
000143dc  mov      x29, sp
000143e0  adrp     x1, #0x6000
000143e4  adrp     x2, #0x6000
000143e8  adrp     x3, #0x7000
000143ec  adrp     x8, #0xe61000
000143f0  mov      w19, #1
000143f4  add      x1, x1, #0xf96
000143f8  add      x2, x2, #0x33f
000143fc  add      x3, x3, #0x792
00014400  mov      w0, #3
00014404  strb     w19, [x8, #0x414]
00014408  bl       #0x1dac0
0001440c  mov      w8, #0x9c
00014410  adrp     x9, #0x161000
00014414  movk     w8, #0xd0, lsl #16
00014418  add      x9, x9, #0x368
0001441c  strb     w19, [x9, x8]
00014420  ldr      x19, [sp, #0x10]
00014424  ldp      x29, x30, [sp], #0x20
00014428  ret      
0001442c  stp      x29, x30, [sp, #-0x60]!
00014430  stp      x28, x27, [sp, #0x10]
00014434  mov      x29, sp
00014438  stp      x26, x25, [sp, #0x20]
0001443c  stp      x24, x23, [sp, #0x30]
00014440  stp      x22, x21, [sp, #0x40]
00014444  stp      x20, x19, [sp, #0x50]
00014448  sub      sp, sp, #0x78, lsl #12
0001444c  sub      sp, sp, #0x60
00014450  adrp     x21, #0x1f000
00014454  str      x7, [sp, #0x40]
00014458  mrs      x19, tpidr_el0
0001445c  mov      x25, x0
00014460  ldr      x8, [x19, #0x28]
00014464  mov      w0, w1
00014468  ldr      x21, [x21, #0x3d0]
0001446c  mov      x26, x6
00014470  mov      w20, w3
00014474  mov      w24, w2
00014478  stur     x8, [x29, #-0x10]
0001447c  mov      w23, w1
00014480  ldp      w22, w27, [x21, #0x58]
00014484  ldr      w28, [x21, #0x60]
00014488  bl       #0x1dc20
0001448c  str      w0, [sp, #0x4c]
00014490  mov      w0, w22
00014494  mov      w1, w27
00014498  mov      w2, w28
0001449c  mov      w3, w23
000144a0  bl       #0x1dc50
000144a4  mov      w22, w0
000144a8  adrp     x0, #0xe61000
000144ac  add      x0, x0, #0x415
000144b0  mov      w1, wzr
000144b4  mov      w2, #0x78000
000144b8  str      x0, [x26]
000144bc  bl       #0x1e060
000144c0  cbz      w23, #0x145b4
000144c4  adrp     x28, #0xed9000
000144c8  ldp      w27, w26, [x21, #0xa4]
000144cc  ldrb     w8, [x28, #0x429]
000144d0  cbz      w8, #0x14504
000144d4  adrp     x1, #0x7000
000144d8  adrp     x2, #0x7000
000144dc  adrp     x3, #0x6000
000144e0  add      x1, x1, #0x3d2
000144e4  add      x2, x2, #0x657
000144e8  add      x3, x3, #0xd73
000144ec  mov      w0, #3
000144f0  mov      w4, w24
000144f4  mov      w5, w20
000144f8  mov      w6, w27
000144fc  mov      w7, w26
00014500  bl       #0x1dac0
00014504  cmp      w27, w24
00014508  b.ne     #0x145e0
0001450c  cmp      w26, w20
00014510  b.ne     #0x145e0
00014514  mov      w20, #0x18
00014518  adrp     x27, #0x161000
0001451c  movk     w20, #0x50, lsl #16
00014520  add      x27, x27, #0x368
00014524  mov      x0, x27
00014528  mov      w1, #0x400000
0001452c  mov      x3, x25
00014530  mov      w4, w23
00014534  ldr      w2, [x27, x20]
00014538  bl       #0x1dc10
0001453c  ldr      w8, [x27, x20]
00014540  adds     w8, w8, w23
00014544  b.vs     #0x14ac0
00014548  mov      w9, #0x18
0001454c  cmp      w8, #0x400, lsl #12
00014550  movk     w9, #0x50, lsl #16
00014554  str      w8, [x27, x9]
00014558  b.lt     #0x14574
0001455c  adds     w8, w8, #0x400, lsl #12
00014560  b.vs     #0x14ac0
00014564  mov      w9, #0x18
00014568  and      w8, w8, #0x3fffff
0001456c  movk     w9, #0x50, lsl #16
00014570  str      w8, [x27, x9]
00014574  mov      w8, #0x10
00014578  movk     w8, #0x50, lsl #16
0001457c  ldr      x8, [x27, x8]
00014580  adds     x8, x8, w23, sxtw
00014584  b.hs     #0x14ac0
00014588  ldp      x11, x20, [x29, #0x70]
0001458c  mov      w9, #0x10
00014590  str      w23, [x21, #0x64]
00014594  ldp      x12, x13, [x29, #0x60]
00014598  movk     w9, #0x50, lsl #16
0001459c  ldr      w10, [x21, #0x28]
000145a0  str      x8, [x27, x9]
000145a4  cbz      w10, #0x1461c
000145a8  mov      w8, #2
000145ac  str      wzr, [x21, #0x28]
000145b0  b        #0x14628
000145b4  adrp     x1, #0x7000
000145b8  adrp     x2, #0x6000
000145bc  adrp     x3, #0x6000
000145c0  add      x1, x1, #0x3d2
000145c4  add      x2, x2, #0xd54
000145c8  add      x3, x3, #0xd73
000145cc  mov      w0, #6
000145d0  mov      w4, wzr
000145d4  bl       #0x1dac0
000145d8  mov      w21, wzr
000145dc  b        #0x14a64
000145e0  adrp     x1, #0x7000
000145e4  adrp     x2, #0x7000
000145e8  adrp     x3, #0x6000
000145ec  add      x1, x1, #0x3d2
000145f0  add      x2, x2, #0xc88
000145f4  add      x3, x3, #0xd73
000145f8  mov      w0, #5
000145fc  mov      w4, w23
00014600  mov      w5, w24
00014604  mov      w6, w20
00014608  mov      w7, w27
0001460c  str      w26, [sp]
00014610  bl       #0x1dac0
00014614  ldr      w21, [sp, #0x4c]
00014618  b        #0x14a64
0001461c  mov      w8, #0x94
00014620  movk     w8, #0xd0, lsl #16
00014624  ldrb     w8, [x27, x8]
00014628  ldr      x9, [sp, #0x40]
0001462c  stp      x13, x12, [sp, #0x28]
00014630  str      x11, [sp, #0x38]
00014634  str      w8, [x9]
00014638  mov      w8, #0x94
0001463c  movk     w8, #0xd0, lsl #16
00014640  ldr      w9, [x21, #0x50]
00014644  strb     wzr, [x27, x8]
00014648  str      w9, [x13]
0001464c  ldr      w8, [x21, #0x54]
00014650  str      w8, [x11]
00014654  ldr      w8, [x21, #0x10]
00014658  str      w8, [x12]
0001465c  str      wzr, [x20]
00014660  ldr      w8, [x21, #0x8c]
00014664  cmp      w8, #1
00014668  b.ne     #0x147f4
0001466c  str      w22, [sp, #0x24]
00014670  ldr      w22, [x21, #0x5c]
00014674  ldp      w28, w25, [x21, #0x84]
00014678  ldrb     w26, [x21, #0x74]
0001467c  mov      w8, #2
00014680  ldr      w27, [x21, #0x78]
00014684  movk     w8, #0x1a00, lsl #16
00014688  ldp      w10, w23, [x21, #0x7c]
0001468c  cmp      w22, w8
00014690  adrp     x1, #0x7000
00014694  adrp     x2, #0x7000
00014698  adrp     x3, #0x6000
0001469c  ldr      w24, [x21, #8]
000146a0  cset     w8, eq
000146a4  ldr      w9, [x21, #0x50]
000146a8  add      x1, x1, #0x3d2
000146ac  add      x2, x2, #0x3de
000146b0  add      x3, x3, #0xd73
000146b4  mov      w0, #3
000146b8  mov      w4, w26
000146bc  mov      w5, w28
000146c0  mov      w6, w25
000146c4  mov      w7, w27
000146c8  stp      w10, w9, [sp, #0x1c]
000146cc  str      wzr, [x21, #0x8c]
000146d0  str      w24, [sp, #0x10]
000146d4  str      w8, [sp, #8]
000146d8  str      w23, [sp]
000146dc  bl       #0x1dac0
000146e0  cmp      w26, #1
000146e4  b.ne     #0x1470c
000146e8  cbnz     w24, #0x1470c
000146ec  mov      w8, #2
000146f0  movk     w8, #0x1a00, lsl #16
000146f4  cmp      w22, w8
000146f8  b.eq     #0x1470c
000146fc  cbz      w28, #0x14740
00014700  mov      w0, w28
00014704  mov      w1, w25
00014708  b        #0x14748
0001470c  cbnz     w24, #0x14728
00014710  mov      w8, #2
00014714  movk     w8, #0x1a00, lsl #16
00014718  cmp      w22, w8
0001471c  b.eq     #0x14728
00014720  mov      w0, wzr
00014724  b        #0x1472c
00014728  mov      w0, #1
0001472c  ldr      w2, [sp, #0x20]
00014730  mov      w1, wzr
00014734  mov      w4, #0x20
00014738  mov      w3, w2
0001473c  b        #0x14754
00014740  mov      w0, #2
00014744  mov      w1, #2
00014748  ldr      w3, [sp, #0x1c]
0001474c  mov      w2, w27
00014750  mov      w4, w23
00014754  bl       #0x1dd60
00014758  adrp     x21, #0x1f000
0001475c  mov      w8, #1
00014760  ldr      w22, [sp, #0x24]
00014764  adrp     x27, #0x161000
00014768  add      x27, x27, #0x368
0001476c  adrp     x28, #0xed9000
00014770  ldr      x21, [x21, #0x3b8]
00014774  str      w8, [x20]
00014778  ldr      x0, [x21]
0001477c  cbnz     x0, #0x14788
00014780  bl       #0x1da80
00014784  str      x0, [x21]
00014788  adrp     x23, #0x7000
0001478c  adrp     x24, #0x6000
00014790  adrp     x25, #0x7000
00014794  adrp     x26, #0x6000
00014798  mov      w20, #0x15
0001479c  add      x23, x23, #0x5b6
000147a0  add      x24, x24, #0x76e
000147a4  add      x25, x25, #0xc54
000147a8  add      x26, x26, #0x14c
000147ac  cbz      x0, #0x147e0
000147b0  mov      x1, x23
000147b4  bl       #0x1db10
000147b8  cbz      x0, #0x147e0
000147bc  mov      w1, wzr
000147c0  mov      w2, #1
000147c4  bl       #0x1db20
000147c8  cbz      w0, #0x147f4
000147cc  mov      w0, #6
000147d0  mov      x1, x24
000147d4  mov      x2, x25
000147d8  mov      x3, x26
000147dc  bl       #0x1dac0
000147e0  cbz      w20, #0x147f4
000147e4  ldr      x0, [x21]
000147e8  sub      w20, w20, #1
000147ec  cbnz     x0, #0x147b0
000147f0  b        #0x147e0
000147f4  ldrb     w8, [x28, #0x429]
000147f8  cbz      w8, #0x1483c
000147fc  ldr      x8, [sp, #0x40]
00014800  adrp     x1, #0x7000
00014804  adrp     x2, #0x6000
00014808  adrp     x3, #0x6000
0001480c  add      x1, x1, #0x3d2
00014810  add      x2, x2, #0xab7
00014814  ldr      w4, [x8]
00014818  add      x3, x3, #0xd73
0001481c  ldr      x8, [sp, #0x28]
00014820  mov      w0, #3
00014824  ldr      w5, [x8]
00014828  ldr      x8, [sp, #0x38]
0001482c  ldr      w6, [x8]
00014830  ldr      x8, [sp, #0x30]
00014834  ldr      w7, [x8]
00014838  bl       #0x1dac0
0001483c  adrp     x8, #0xe61000
00014840  ldr      w24, [sp, #0x4c]
00014844  ldr      w9, [x8, #0x40c]
00014848  cmp      w9, w22
0001484c  b.ge     #0x14880
00014850  add      w4, w9, #1
00014854  adrp     x1, #0x7000
00014858  adrp     x2, #0x7000
0001485c  adrp     x3, #0x6000
00014860  add      x1, x1, #0x3d2
00014864  add      x2, x2, #0x84a
00014868  str      w4, [x8, #0x40c]
0001486c  add      x3, x3, #0xd73
00014870  mov      w0, #3
00014874  mov      w5, w24
00014878  bl       #0x1dac0
0001487c  b        #0x14a60
00014880  adrp     x0, #0xe61000
00014884  mov      w1, w24
00014888  add      x0, x0, #0x415
0001488c  bl       #0x1dc30
00014890  adrp     x20, #0xe61000
00014894  mov      w21, w0
00014898  ldrb     w8, [x20, #0x410]
0001489c  cmp      w8, #1
000148a0  b.ne     #0x148d8
000148a4  cbnz     w21, #0x148d8
000148a8  adrp     x1, #0x7000
000148ac  adrp     x2, #0x6000
000148b0  adrp     x3, #0x6000
000148b4  add      x1, x1, #0x3d2
000148b8  add      x2, x2, #0x34d
000148bc  add      x3, x3, #0xd73
000148c0  mov      w0, #3
000148c4  mov      w4, w24
000148c8  bl       #0x1dac0
000148cc  mov      w0, #0x1388
000148d0  bl       #0x1dbf0
000148d4  mov      w21, w24
000148d8  cbz      w21, #0x14954
000148dc  adrp     x8, #0xed9000
000148e0  strb     wzr, [x20, #0x410]
000148e4  ldrb     w8, [x8, #0x428]
000148e8  cbz      w8, #0x1497c
000148ec  add      x0, sp, #0x50
000148f0  mov      w1, wzr
000148f4  mov      w2, #0x78000
000148f8  add      w8, w21, #3
000148fc  cmp      w21, #0
00014900  csel     w8, w8, w21, lt
00014904  sbfx     x22, x8, #2, #0x1e
00014908  bl       #0x1e060
0001490c  adrp     x2, #0xe61000
00014910  add      x0, sp, #0x50
00014914  add      x2, x2, #0x415
00014918  mov      w1, #5
0001491c  mov      w3, #3
00014920  mov      x4, x22
00014924  bl       #0x1dd00
00014928  adrp     x8, #0x1f000
0001492c  ldr      x8, [x8, #0x3e8]
00014930  ldr      x3, [x8]
00014934  cbz      x3, #0x1497c
00014938  adrp     x0, #0xe61000
0001493c  sxtw     x2, w21
00014940  add      x0, x0, #0x415
00014944  mov      w1, #1
00014948  mov      w4, #0x78000
0001494c  bl       #0x1de50
00014950  b        #0x1497c
00014954  ldrb     w8, [x20, #0x410]
00014958  tbnz     w8, #0, #0x1497c
0001495c  adrp     x1, #0x7000
00014960  adrp     x2, #0x7000
00014964  adrp     x3, #0x6000
00014968  add      x1, x1, #0x3d2
0001496c  add      x2, x2, #0x691
00014970  add      x3, x3, #0xd73
00014974  mov      w0, #5
00014978  bl       #0x1dac0
0001497c  bl       #0x1dd70
00014980  adrp     x23, #0xe61000
00014984  adrp     x22, #0xe61000
00014988  tbz      w0, #0, #0x14a18
0001498c  ldrb     w8, [x23, #0x414]
00014990  cbnz     w8, #0x14a18
00014994  adrp     x1, #0x7000
00014998  adrp     x2, #0x7000
0001499c  adrp     x3, #0x6000
000149a0  mov      w8, #0x3c
000149a4  add      x1, x1, #0x3d2
000149a8  add      x2, x2, #0x96a
000149ac  add      x3, x3, #0xd73
000149b0  mov      w0, #5
000149b4  str      w8, [x22, #0x408]
000149b8  bl       #0x1dac0
000149bc  mov      w9, #8
000149c0  mov      w8, #0x500000
000149c4  movk     w9, #0x50, lsl #16
000149c8  mov      w10, #0x10
000149cc  movk     w10, #0x50, lsl #16
000149d0  str      xzr, [x27, x8]
000149d4  mov      w8, #0x18
000149d8  str      wzr, [x27, x9]
000149dc  mov      w9, #0x30
000149e0  movk     w8, #0x50, lsl #16
000149e4  movk     w9, #0xa0, lsl #16
000149e8  str      xzr, [x27, x10]
000149ec  mov      w10, #0x38
000149f0  movk     w10, #0xa0, lsl #16
000149f4  str      wzr, [x27, x8]
000149f8  mov      w8, #0x40
000149fc  str      xzr, [x27, x9]
00014a00  mov      w9, #0x48
00014a04  movk     w8, #0xa0, lsl #16
00014a08  movk     w9, #0xa0, lsl #16
00014a0c  str      wzr, [x27, x10]
00014a10  str      xzr, [x27, x8]
00014a14  str      wzr, [x27, x9]
00014a18  ldr      w8, [x22, #0x408]
00014a1c  strb     wzr, [x23, #0x414]
00014a20  subs     w20, w8, #1
00014a24  b.lt     #0x14a64
00014a28  adrp     x0, #0xe61000
00014a2c  mov      w1, wzr
00014a30  add      x0, x0, #0x415
00014a34  mov      w2, #0x78000
00014a38  str      w20, [x22, #0x408]
00014a3c  bl       #0x1e060
00014a40  mov      w8, #0xcccd
00014a44  mov      w9, #0x9999
00014a48  movk     w8, #0xcccc, lsl #16
00014a4c  movk     w9, #0x1999, lsl #16
00014a50  mul      w8, w20, w8
00014a54  ror      w8, w8, #1
00014a58  cmp      w8, w9
00014a5c  b.ls     #0x14a9c
00014a60  mov      w21, w24
00014a64  ldr      x8, [x19, #0x28]
00014a68  ldur     x9, [x29, #-0x10]
00014a6c  cmp      x8, x9
00014a70  b.ne     #0x14ac4
00014a74  mov      w0, w21
00014a78  add      sp, sp, #0x78, lsl #12
00014a7c  add      sp, sp, #0x60
00014a80  ldp      x20, x19, [sp, #0x50]
00014a84  ldp      x22, x21, [sp, #0x40]
00014a88  ldp      x24, x23, [sp, #0x30]
00014a8c  ldp      x26, x25, [sp, #0x20]
00014a90  ldp      x28, x27, [sp, #0x10]
00014a94  ldp      x29, x30, [sp], #0x60
00014a98  ret      
00014a9c  adrp     x1, #0x7000
00014aa0  adrp     x2, #0x7000
00014aa4  adrp     x3, #0x6000
00014aa8  add      x1, x1, #0x3d2
00014aac  add      x2, x2, #0x986
00014ab0  add      x3, x3, #0xd73
00014ab4  mov      w0, #5
00014ab8  mov      w4, w20
00014abc  b        #0x14874
00014ac0  bl       #0x1daf0
00014ac4  bl       #0x1e020
00014ac8  adrp     x8, #0x1f000
00014acc  ldr      x8, [x8, #0x3d0]
00014ad0  ldp      w9, w10, [x8, #0x58]
00014ad4  ldp      w11, w8, [x8, #0x50]
00014ad8  str      w9, [x0]
00014adc  str      w10, [x1]
00014ae0  str      w11, [x2]
00014ae4  str      w8, [x3]
00014ae8  ret      
00014aec  sub      sp, sp, #0xb0
00014af0  stp      x29, x30, [sp, #0x90]
00014af4  add      x29, sp, #0x90
00014af8  str      x19, [sp, #0xa0]
00014afc  mrs      x19, tpidr_el0
00014b00  adrp     x0, #0x7000
00014b04  movi     v0.2d, #0000000000000000
00014b08  adrp     x2, #0x6000
00014b0c  ldr      x8, [x19, #0x28]
00014b10  add      x0, x0, #0x2f1
00014b14  add      x2, x2, #0xbb8
00014b18  mov      x1, sp
00014b1c  stur     x8, [x29, #-8]
00014b20  stp      q0, q0, [sp, #0x60]
00014b24  stp      q0, q0, [sp, #0x40]
00014b28  stp      q0, q0, [sp, #0x20]
00014b2c  stp      q0, q0, [sp]
00014b30  bl       #0x1dc90
00014b34  ldr      w8, [sp]
00014b38  mov      w10, #0x3241
00014b3c  ldrb     w9, [sp, #4]
00014b40  movk     w10, #0x5044, lsl #16
00014b44  eor      w8, w8, w10
00014b48  ldr      x10, [x19, #0x28]
00014b4c  orr      w8, w8, w9
00014b50  ldur     x9, [x29, #-8]
00014b54  cmp      w8, #0
00014b58  cset     w0, eq
00014b5c  cmp      x10, x9
00014b60  b.ne     #0x14b74
00014b64  ldp      x29, x30, [sp, #0x90]
00014b68  ldr      x19, [sp, #0xa0]
00014b6c  add      sp, sp, #0xb0
00014b70  ret      
00014b74  bl       #0x1e020
00014b78  sub      sp, sp, #0xb0
00014b7c  stp      x29, x30, [sp, #0x90]
00014b80  add      x29, sp, #0x90
00014b84  str      x19, [sp, #0xa0]
00014b88  mrs      x19, tpidr_el0
00014b8c  adrp     x0, #0x7000
00014b90  movi     v0.2d, #0000000000000000
00014b94  adrp     x2, #0x6000
00014b98  ldr      x8, [x19, #0x28]
00014b9c  add      x0, x0, #0x2f1
00014ba0  add      x2, x2, #0xbb8
00014ba4  mov      x1, sp
00014ba8  stur     x8, [x29, #-8]
00014bac  stp      q0, q0, [sp, #0x60]
00014bb0  stp      q0, q0, [sp, #0x40]
00014bb4  stp      q0, q0, [sp, #0x20]
00014bb8  stp      q0, q0, [sp]
00014bbc  bl       #0x1dc90
00014bc0  ldr      w8, [sp]
00014bc4  mov      w10, #0x5355
00014bc8  movk     w10, #0x42, lsl #16
00014bcc  ldr      x9, [x19, #0x28]
00014bd0  ldur     x11, [x29, #-8]
00014bd4  cmp      w8, w10
00014bd8  cset     w0, eq
00014bdc  cmp      x9, x11
00014be0  b.ne     #0x14bf4
00014be4  ldp      x29, x30, [sp, #0x90]
00014be8  ldr      x19, [sp, #0xa0]
00014bec  add      sp, sp, #0xb0
00014bf0  ret      
00014bf4  bl       #0x1e020
00014bf8  sub      sp, sp, #0xb0
00014bfc  stp      x29, x30, [sp, #0x90]
00014c00  add      x29, sp, #0x90
00014c04  str      x19, [sp, #0xa0]
00014c08  mrs      x19, tpidr_el0
00014c0c  adrp     x0, #0x6000
00014c10  movi     v0.2d, #0000000000000000
00014c14  adrp     x2, #0x6000
00014c18  ldr      x8, [x19, #0x28]
00014c1c  add      x0, x0, #0x87a
00014c20  add      x2, x2, #0xc4d
00014c24  mov      x1, sp
00014c28  stur     x8, [x29, #-8]
00014c2c  stp      q0, q0, [sp, #0x60]
00014c30  stp      q0, q0, [sp, #0x40]
00014c34  stp      q0, q0, [sp, #0x20]
00014c38  stp      q0, q0, [sp]
00014c3c  bl       #0x1dc90
00014c40  mov      x0, sp
00014c44  bl       #0x1dca0
00014c48  ldr      x8, [x19, #0x28]
00014c4c  ldur     x9, [x29, #-8]
00014c50  cmp      x8, x9
00014c54  b.ne     #0x14c68
00014c58  ldp      x29, x30, [sp, #0x90]
00014c5c  ldr      x19, [sp, #0xa0]
00014c60  add      sp, sp, #0xb0
00014c64  ret      
00014c68  bl       #0x1e020
00014c6c  stp      d9, d8, [sp, #-0x40]!
00014c70  stp      x29, x30, [sp, #0x10]
00014c74  add      x29, sp, #0x10
00014c78  str      x21, [sp, #0x20]
00014c7c  stp      x20, x19, [sp, #0x30]
00014c80  mov      w19, w2
00014c84  fmov     s8, s1
00014c88  fmov     s9, s0
00014c8c  mov      w21, w1
00014c90  fcvt     d1, s1
00014c94  fcvt     d0, s0
00014c98  mov      w20, w0
00014c9c  adrp     x1, #0x7000
00014ca0  adrp     x2, #0x6000
00014ca4  adrp     x3, #0x6000
00014ca8  add      x1, x1, #0x3d2
00014cac  add      x2, x2, #0x46b
00014cb0  add      x3, x3, #0x277
00014cb4  mov      w0, #3
00014cb8  mov      w4, w20
00014cbc  mov      w5, w21
00014cc0  mov      w6, w19
00014cc4  bl       #0x1dac0
00014cc8  cmp      w20, #0xa
00014ccc  b.hs     #0x14d58
00014cd0  mov      w8, #0xd70a
00014cd4  mov      w10, #0xd70a
00014cd8  movk     w8, #0x3c23, lsl #16
00014cdc  movk     w10, #0xbc23, lsl #16
00014ce0  sxtw     x9, w20
00014ce4  mov      w0, w20
00014ce8  lsl      x9, x9, #2
00014cec  fmov     s0, w8
00014cf0  adrp     x8, #0xedc000
00014cf4  ldp      x29, x30, [sp, #0x10]
00014cf8  add      x8, x8, #0x614
00014cfc  fcmp     s9, s0
00014d00  fmov     s0, w10
00014d04  nop      
00014d08  adr      x10, #0x20cfc
00014d0c  cset     w11, gt
00014d10  fcmp     s9, s0
00014d14  str      w21, [x10, x9]
00014d18  adrp     x10, #0xedc000
00014d1c  add      x10, x10, #0x4f8
00014d20  ldr      x21, [sp, #0x20]
00014d24  str      s9, [x10, x9]
00014d28  nop      
00014d2c  adr      x10, #0x20d2c
00014d30  str      s8, [x10, x9]
00014d34  cset     w10, lt
00014d38  orr      w10, w11, w10
00014d3c  adrp     x11, #0xedc000
00014d40  add      x11, x11, #0x520
00014d44  str      w10, [x8, x9]
00014d48  str      w19, [x11, x9]
00014d4c  ldp      x20, x19, [sp, #0x30]
00014d50  ldp      d9, d8, [sp], #0x40
00014d54  b        #0x1dec0
00014d58  mov      w0, #0x12
00014d5c  bl       #0x1dfe0
00014d60  stp      d9, d8, [sp, #-0x20]!
00014d64  stp      x29, x30, [sp, #0x10]
00014d68  add      x29, sp, #0x10
00014d6c  fmov     s8, s0
00014d70  fcvt     d0, s0
00014d74  adrp     x1, #0x7000
00014d78  adrp     x2, #0x7000
00014d7c  adrp     x3, #0x7000
00014d80  add      x1, x1, #0x3d2
00014d84  add      x2, x2, #0xb6
00014d88  add      x3, x3, #0x4fa
00014d8c  mov      w0, #3
00014d90  bl       #0x1dac0
00014d94  mov      w8, #0xcccd
00014d98  movk     w8, #0x3d4c, lsl #16
00014d9c  fmov     s0, w8
00014da0  adrp     x8, #0x7000
00014da4  fmul     s0, s8, s0
00014da8  ldr      d9, [x8, #0xfd8]
00014dac  adrp     x8, #0xedc000
00014db0  fcvt     d0, s0
00014db4  str      s8, [x8, #0x610]
00014db8  fmul     d0, d0, d9
00014dbc  bl       #0x1e070
00014dc0  mov      w8, #0xcccd
00014dc4  movk     w8, #0xbd4c, lsl #16
00014dc8  fmov     s1, w8
00014dcc  fmul     s1, s8, s1
00014dd0  fcvt     d1, s1
00014dd4  fmul     d1, d1, d9
00014dd8  fmov     d9, d0
00014ddc  fmov     d0, d1
00014de0  bl       #0x1e070
00014de4  fcmp     s8, #0.0
00014de8  adrp     x8, #0x20000
00014dec  ldp      x29, x30, [sp, #0x10]
00014df0  fcsel    d0, d9, d0, gt
00014df4  fcvt     s0, d0
00014df8  str      s0, [x8, #0xd28]
00014dfc  ldp      d9, d8, [sp], #0x20
00014e00  ret      
00014e04  stp      x29, x30, [sp, #-0x20]!
00014e08  stp      x20, x19, [sp, #0x10]
00014e0c  mov      x29, sp
00014e10  mov      w19, w1
00014e14  mov      w20, w0
00014e18  adrp     x1, #0x7000
00014e1c  adrp     x2, #0x7000
00014e20  adrp     x3, #0x7000
00014e24  add      x1, x1, #0x3d2
00014e28  add      x2, x2, #0x866
00014e2c  add      x3, x3, #0x87b
00014e30  mov      w0, #3
00014e34  mov      w4, w20
00014e38  mov      w5, w19
00014e3c  bl       #0x1dac0
00014e40  mov      w0, w20
00014e44  mov      w1, w19
00014e48  ldp      x20, x19, [sp, #0x10]
00014e4c  ldp      x29, x30, [sp], #0x20
00014e50  b        #0x1dd80
00014e54  ldr      x8, [sp]
00014e58  str      x8, [sp]
00014e5c  b        #0x1dd30
00014e60  sub      sp, sp, #0x90
00014e64  stp      x29, x30, [sp, #0x40]
00014e68  add      x29, sp, #0x40
00014e6c  str      x25, [sp, #0x50]
00014e70  stp      x24, x23, [sp, #0x60]
00014e74  stp      x22, x21, [sp, #0x70]
00014e78  stp      x20, x19, [sp, #0x80]
00014e7c  mrs      x20, tpidr_el0
00014e80  mov      x19, x7
00014e84  ldr      x8, [x20, #0x28]
00014e88  sub      x9, x29, #0x18
00014e8c  ldp      x23, x22, [x29, #0x60]
00014e90  sub      x10, x29, #0x14
00014e94  sub      x11, x29, #0x10
00014e98  ldp      x25, x24, [x29, #0x50]
00014e9c  stur     x8, [x29, #-8]
00014ea0  sub      x8, x29, #0x1c
00014ea4  sub      x7, x29, #0xc
00014ea8  ldr      x21, [x29, #0x70]
00014eac  stp      xzr, xzr, [x29, #-0x18]
00014eb0  stur     wzr, [x29, #-0x1c]
00014eb4  stp      x9, x8, [sp, #0x10]
00014eb8  stp      x11, x10, [sp]
00014ebc  bl       #0x1dd50
00014ec0  ldp      w7, w4, [x29, #-0x10]
00014ec4  ldp      w6, w5, [x29, #-0x18]
00014ec8  ldur     w8, [x29, #-0x1c]
00014ecc  adrp     x9, #0xed9000
00014ed0  str      w0, [x19]
00014ed4  str      w4, [x25]
00014ed8  str      w7, [x24]
00014edc  str      w5, [x23]
00014ee0  str      w6, [x22]
00014ee4  str      w8, [x21]
00014ee8  ldrb     w9, [x9, #0x429]
00014eec  cbz      w9, #0x14f14
00014ef0  adrp     x1, #0x6000
00014ef4  adrp     x2, #0x7000
00014ef8  adrp     x3, #0x7000
00014efc  add      x1, x1, #0xf96
00014f00  add      x2, x2, #0x9b1
00014f04  add      x3, x3, #0xad0
00014f08  mov      w0, #3
00014f0c  str      w8, [sp]
00014f10  bl       #0x1dac0
00014f14  ldr      x8, [x20, #0x28]
00014f18  ldur     x9, [x29, #-8]
00014f1c  cmp      x8, x9
00014f20  b.ne     #0x14f40
00014f24  ldp      x20, x19, [sp, #0x80]
00014f28  ldp      x22, x21, [sp, #0x70]
00014f2c  ldp      x24, x23, [sp, #0x60]
00014f30  ldp      x29, x30, [sp, #0x40]
00014f34  ldr      x25, [sp, #0x50]
00014f38  add      sp, sp, #0x90
00014f3c  ret      
00014f40  bl       #0x1e020
00014f44  stp      d9, d8, [sp, #-0x20]!
00014f48  stp      x29, x30, [sp, #0x10]
00014f4c  add      x29, sp, #0x10
00014f50  fmov     s8, s0
00014f54  fcvt     d0, s0
00014f58  adrp     x1, #0x7000
00014f5c  adrp     x2, #0x7000
00014f60  adrp     x3, #0x7000
00014f64  add      x1, x1, #0x3d2
00014f68  add      x2, x2, #0xb6
00014f6c  add      x3, x3, #0x4fa
00014f70  mov      w0, #3
00014f74  bl       #0x1dac0
00014f78  mov      w8, #0xcccd
00014f7c  movk     w8, #0x3d4c, lsl #16
00014f80  fmov     s0, w8
00014f84  adrp     x8, #0x7000
00014f88  fmul     s0, s8, s0
00014f8c  ldr      d9, [x8, #0xfd8]
00014f90  adrp     x8, #0xedc000
00014f94  fcvt     d0, s0
00014f98  str      s8, [x8, #0x610]
00014f9c  fmul     d0, d0, d9
00014fa0  bl       #0x1e070
00014fa4  mov      w8, #0xcccd
00014fa8  movk     w8, #0xbd4c, lsl #16
00014fac  fmov     s1, w8
00014fb0  fmul     s1, s8, s1
00014fb4  fcvt     d1, s1
00014fb8  fmul     d1, d1, d9
00014fbc  fmov     d9, d0
00014fc0  fmov     d0, d1
00014fc4  bl       #0x1e070
00014fc8  fcmp     s8, #0.0
00014fcc  adrp     x8, #0x20000
00014fd0  ldp      x29, x30, [sp, #0x10]
00014fd4  fcsel    d0, d9, d0, gt
00014fd8  fcvt     s0, d0
00014fdc  str      s0, [x8, #0xd28]
00014fe0  ldp      d9, d8, [sp], #0x20
00014fe4  ret      
00014fe8  cmp      w2, #1
00014fec  b.lt     #0x1500c
00014ff0  ldrh     w8, [x1]
00014ff4  subs     w2, w2, #1
00014ff8  ldrb     w9, [x1, #2]
00014ffc  add      x1, x1, #3
00015000  bfi      w8, w9, #0x10, #8
00015004  str      w8, [x0], #4
00015008  b.ne     #0x14ff0
0001500c  ret      
00015010  stp      x29, x30, [sp, #-0x10]!
00015014  mov      x29, sp
00015018  cmp      w2, #1
0001501c  b.lt     #0x15100
00015020  sxtw     x8, w2
00015024  sub      x9, x8, #1
00015028  lsr      x10, x9, #1
0001502c  mov      w9, #0x1fffffff
00015030  cmp      x10, x9
00015034  csel     x9, x10, x9, lo
00015038  cmp      x9, #0x10
0001503c  b.lo     #0x1506c
00015040  mov      w11, #0x1fffffff
00015044  cmp      x10, x11
00015048  csel     x10, x10, x11, lo
0001504c  add      x11, x1, x10, lsl #1
00015050  add      x11, x11, #2
00015054  cmp      x11, x0
00015058  b.ls     #0x15078
0001505c  add      x10, x0, x10, lsl #2
00015060  add      x10, x10, #4
00015064  cmp      x10, x1
00015068  b.ls     #0x15078
0001506c  mov      x9, xzr
00015070  mov      x10, xzr
00015074  b        #0x150b8
00015078  add      x9, x9, #1
0001507c  mov      w10, #0x10
00015080  and      x11, x9, #0xf
00015084  tst      x9, #0xf
00015088  csel     x10, x10, x11, eq
0001508c  mov      x12, x1
00015090  movi     v0.2d, #0000000000000000
00015094  sub      x11, x9, x10
00015098  lsl      x9, x11, #1
0001509c  lsl      x10, x11, #2
000150a0  mov      x13, x0
000150a4  ld2      {v2.16b, v3.16b}, [x12], #32
000150a8  mov      v1.16b, v0.16b
000150ac  subs     x11, x11, #0x10
000150b0  st4      {v0.16b, v1.16b, v2.16b, v3.16b}, [x13], #64
000150b4  b.ne     #0x150a4
000150b8  mov      w11, #4
000150bc  add      x12, x10, x0
000150c0  movk     w11, #0x8000, lsl #16
000150c4  add      x12, x12, #3
000150c8  add      w10, w10, w11
000150cc  add      x11, x1, #1
000150d0  add      x13, x11, x9
000150d4  sturh    wzr, [x12, #-3]
000150d8  ldurb    w14, [x13, #-1]
000150dc  sturb    w14, [x12, #-1]
000150e0  ldrb     w13, [x13]
000150e4  strb     w13, [x12]
000150e8  cbz      w10, #0x15108
000150ec  add      x9, x9, #2
000150f0  add      w10, w10, #4
000150f4  add      x12, x12, #4
000150f8  cmp      x9, x8
000150fc  b.lt     #0x150d0
00015100  ldp      x29, x30, [sp], #0x10
00015104  ret      
00015108  bl       #0x1daf0
0001510c  stp      x29, x30, [sp, #-0x10]!
00015110  mov      x29, sp
00015114  sbfiz    x8, x1, #3, #0x20
00015118  cmp      x8, w8, sxtw
0001511c  b.ne     #0x15140
00015120  sbfiz    x9, x2, #2, #0x20
00015124  cmp      x9, w9, sxtw
00015128  b.ne     #0x15140
0001512c  add      x8, x0, w8, sxtw
00015130  ldr      s0, [x8, w9, sxtw]
00015134  fcvtzs   w0, s0, #0x1f
00015138  ldp      x29, x30, [sp], #0x10
0001513c  ret      
00015140  bl       #0x1db90
00015144  stp      x29, x30, [sp, #-0x10]!
00015148  mov      x29, sp
0001514c  cmp      w2, #1
00015150  b.lt     #0x151bc
00015154  mov      x8, xzr
00015158  sxtw     x9, w2
0001515c  mov      w10, #0x7ffffff8
00015160  add      x11, x1, x8
00015164  add      x13, x0, x8
00015168  cmp      w8, w10
0001516c  ldrb     w12, [x11, #4]
00015170  strb     w12, [x13]
00015174  ldrb     w12, [x11, #5]
00015178  strb     w12, [x13, #1]
0001517c  ldrb     w12, [x11]
00015180  strb     w12, [x13, #2]
00015184  ldrb     w12, [x11, #1]
00015188  strb     w12, [x13, #3]
0001518c  ldrb     w12, [x11, #6]
00015190  strb     w12, [x13, #4]
00015194  ldrb     w12, [x11, #7]
00015198  strb     w12, [x13, #5]
0001519c  ldrb     w12, [x11, #2]
000151a0  strb     w12, [x13, #6]
000151a4  ldrb     w11, [x11, #3]
000151a8  strb     w11, [x13, #7]
000151ac  b.eq     #0x151c4
000151b0  add      x8, x8, #8
000151b4  cmp      x8, x9
000151b8  b.lt     #0x15160
000151bc  ldp      x29, x30, [sp], #0x10
000151c0  ret      
000151c4  bl       #0x1daf0
000151c8  sub      sp, sp, #0x50
000151cc  stp      x29, x30, [sp, #0x20]
000151d0  add      x29, sp, #0x20
000151d4  str      x21, [sp, #0x30]
000151d8  stp      x20, x19, [sp, #0x40]
000151dc  mov      w21, w2
000151e0  mov      x20, x1
000151e4  ldrb     w3, [x1]
000151e8  adrp     x2, #0x6000
000151ec  ldrb     w4, [x1, #1]
000151f0  mov      x19, x0
000151f4  ldrb     w5, [x1, #2]
000151f8  add      x2, x2, #0x95a
000151fc  ldrb     w6, [x1, #3]
00015200  mov      w0, #6
00015204  ldrb     w7, [x1, #4]
00015208  ldrb     w8, [x1, #5]
0001520c  ldrb     w9, [x1, #6]
00015210  ldrb     w10, [x1, #7]
00015214  adrp     x1, #0x6000
00015218  add      x1, x1, #0xf96
0001521c  str      w8, [sp]
00015220  str      w9, [sp, #8]
00015224  str      w10, [sp, #0x10]
00015228  bl       #0x1dac0
0001522c  cmp      w21, #1
00015230  b.lt     #0x1529c
00015234  mov      x8, xzr
00015238  sxtw     x9, w21
0001523c  mov      w10, #0x7ffffff8
00015240  add      x11, x20, x8
00015244  add      x13, x19, x8
00015248  cmp      w8, w10
0001524c  ldrb     w12, [x11]
00015250  strb     w12, [x13]
00015254  ldrb     w12, [x11, #1]
00015258  strb     w12, [x13, #1]
0001525c  ldrb     w12, [x11, #4]
00015260  strb     w12, [x13, #2]
00015264  ldrb     w12, [x11, #5]
00015268  strb     w12, [x13, #3]
0001526c  ldrb     w12, [x11, #2]
00015270  strb     w12, [x13, #4]
00015274  ldrb     w12, [x11, #3]
00015278  strb     w12, [x13, #5]
0001527c  ldrb     w12, [x11, #6]
00015280  strb     w12, [x13, #6]
00015284  ldrb     w11, [x11, #7]
00015288  strb     w11, [x13, #7]
0001528c  b.eq     #0x152f4
00015290  add      x8, x8, #8
00015294  cmp      x8, x9
00015298  b.lt     #0x15240
0001529c  adrp     x1, #0x6000
000152a0  adrp     x2, #0x6000
000152a4  ldrb     w3, [x19]
000152a8  add      x1, x1, #0xf96
000152ac  ldrb     w4, [x19, #1]
000152b0  add      x2, x2, #0xf31
000152b4  ldrb     w5, [x19, #2]
000152b8  mov      w0, #6
000152bc  ldrb     w6, [x19, #3]
000152c0  ldrb     w7, [x19, #4]
000152c4  ldrb     w8, [x19, #5]
000152c8  ldrb     w9, [x19, #6]
000152cc  ldrb     w10, [x19, #7]
000152d0  str      w8, [sp]
000152d4  str      w9, [sp, #8]
000152d8  str      w10, [sp, #0x10]
000152dc  bl       #0x1dac0
000152e0  ldp      x20, x19, [sp, #0x40]
000152e4  ldp      x29, x30, [sp, #0x20]
000152e8  ldr      x21, [sp, #0x30]
000152ec  add      sp, sp, #0x50
000152f0  ret      
000152f4  bl       #0x1daf0
000152f8  stp      x29, x30, [sp, #-0x10]!
000152fc  mov      x29, sp
00015300  mov      x8, xzr
00015304  add      x9, x0, #3
00015308  cmp      w8, w1
0001530c  b.ge     #0x15354
00015310  add      x10, x9, x8
00015314  cmn      w8, #8
00015318  add      x8, x8, #8
0001531c  ldrb     w11, [x10, #3]
00015320  ldrb     w12, [x10, #1]
00015324  ldurb    w13, [x10, #-3]
00015328  ldrb     w14, [x10, #4]
0001532c  sturb    w11, [x10, #-3]
00015330  ldrb     w15, [x10]
00015334  ldurb    w11, [x10, #-2]
00015338  sturb    w12, [x10, #-2]
0001533c  strb     w13, [x10]
00015340  strb     w14, [x10, #1]
00015344  strb     w15, [x10, #3]
00015348  strb     w11, [x10, #4]
0001534c  b.vc     #0x15308
00015350  bl       #0x1daf0
00015354  ldp      x29, x30, [sp], #0x10
00015358  ret      
0001535c  stp      x29, x30, [sp, #-0x10]!
00015360  mov      x29, sp
00015364  adrp     x9, #0x7000
00015368  mov      x8, xzr
0001536c  ldr      d0, [x9, #0xf20]
00015370  cmp      w8, w1
00015374  b.ge     #0x15398
00015378  ldr      d1, [x0, x8]
0001537c  cmn      w8, #8
00015380  mov      v1.d[1], v1.d[0]
00015384  tbl      v1.8b, {v1.16b}, v0.8b
00015388  str      d1, [x0, x8]
0001538c  add      x8, x8, #8
00015390  b.vc     #0x15370
00015394  bl       #0x1daf0
00015398  ldp      x29, x30, [sp], #0x10
0001539c  ret      
000153a0  fcvtzs   w9, d0
000153a4  mov      w8, #0x3ff
000153a8  bic      w9, w9, w9, asr #31
000153ac  cmp      w9, #0x3ff
000153b0  csel     w8, w9, w8, lo
000153b4  nop      
000153b8  adr      x9, #0x8118
000153bc  ldr      d0, [x9, w8, uxtw #3]
000153c0  ret      
000153c4  sub      sp, sp, #0xb0
000153c8  stp      x29, x30, [sp, #0x90]
000153cc  add      x29, sp, #0x90
000153d0  stp      x20, x19, [sp, #0xa0]
000153d4  mrs      x20, tpidr_el0
000153d8  mov      w4, w0
000153dc  movi     v0.2d, #0000000000000000
000153e0  ldr      x8, [x20, #0x28]
000153e4  mov      x0, sp
000153e8  mov      w19, w1
000153ec  stur     x8, [x29, #-8]
000153f0  stp      q0, q0, [sp, #0x60]
000153f4  stp      q0, q0, [sp, #0x40]
000153f8  stp      q0, q0, [sp, #0x20]
000153fc  stp      q0, q0, [sp]
00015400  bl       #0x17a24
00015404  adrp     x0, #0x6000
00015408  mov      x1, sp
0001540c  add      x0, x0, #0x6b0
00015410  bl       #0x1de10
00015414  movi     v0.2d, #0000000000000000
00015418  mov      x0, sp
0001541c  mov      w4, w19
00015420  stp      q0, q0, [sp, #0x60]
00015424  stp      q0, q0, [sp, #0x40]
00015428  stp      q0, q0, [sp, #0x20]
0001542c  stp      q0, q0, [sp]
00015430  bl       #0x17a24
00015434  adrp     x0, #0x6000
00015438  mov      x1, sp
0001543c  add      x0, x0, #0xae7
00015440  bl       #0x1de10
00015444  ldr      x8, [x20, #0x28]
00015448  ldur     x9, [x29, #-8]
0001544c  cmp      x8, x9
00015450  b.ne     #0x15464
00015454  ldp      x20, x19, [sp, #0xa0]
00015458  ldp      x29, x30, [sp, #0x90]
0001545c  add      sp, sp, #0xb0
00015460  ret      
00015464  bl       #0x1e020
00015468  stp      x29, x30, [sp, #-0x10]!
0001546c  mov      x29, sp
00015470  cmp      w2, #0x20
00015474  b.eq     #0x154f8
00015478  cmp      w2, #0x18
0001547c  b.eq     #0x154f8
00015480  cmp      w2, #0x10
00015484  b.ne     #0x15550
00015488  add      w8, w1, #3
0001548c  cmp      w1, #0
00015490  csel     w8, w8, w1, lt
00015494  movi     d1, #0000000000000000
00015498  movi     d0, #0000000000000000
0001549c  mov      x9, xzr
000154a0  asr      w8, w8, #2
000154a4  sxtw     x10, w1
000154a8  mov      w11, #-0xffffffff80000000
000154ac  cmp      x9, x10
000154b0  b.ge     #0x1555c
000154b4  add      x12, x0, x9
000154b8  add      x9, x9, #4
000154bc  ldrsh    w13, [x12]
000154c0  ldrsh    w12, [x12, #2]
000154c4  cmp      w13, #0
000154c8  cneg     w13, w13, mi
000154cc  cmp      w12, #0
000154d0  cneg     w12, w12, mi
000154d4  and      w13, w13, #0xffff
000154d8  and      w12, w12, #0xffff
000154dc  cmp      w9, w11
000154e0  ucvtf    d2, w13
000154e4  ucvtf    d3, w12
000154e8  fadd     d0, d0, d2
000154ec  fadd     d1, d1, d3
000154f0  b.ne     #0x154ac
000154f4  b        #0x15544
000154f8  add      w8, w1, #7
000154fc  cmp      w1, #0
00015500  csel     w8, w8, w1, lt
00015504  mov      x9, xzr
00015508  movi     v0.2d, #0000000000000000
0001550c  asr      w8, w8, #3
00015510  sxtw     x10, w1
00015514  mov      w11, #-0xffffffff80000000
00015518  cmp      x9, x10
0001551c  b.ge     #0x15548
00015520  ldr      d1, [x0, x9]
00015524  add      x9, x9, #8
00015528  cmp      w9, w11
0001552c  sshr     v1.2s, v1.2s, #0x10
00015530  abs      v1.2s, v1.2s
00015534  sshll    v1.2d, v1.2s, #0
00015538  scvtf    v1.2d, v1.2d
0001553c  fadd     v0.2d, v0.2d, v1.2d
00015540  b.ne     #0x15518
00015544  bl       #0x1daf0
00015548  mov      d1, v0.d[1]
0001554c  b        #0x1555c
00015550  movi     d1, #0000000000000000
00015554  movi     d0, #0000000000000000
00015558  mov      w8, wzr
0001555c  mov      x9, #0x3fa0000000000000
00015560  scvtf    d3, w8
00015564  mov      w10, #0x3ff
00015568  fmov     d2, x9
0001556c  fmul     d0, d0, d2
00015570  fmul     d1, d1, d2
00015574  fdiv     d0, d0, d3
00015578  fdiv     d1, d1, d3
0001557c  fcvtzs   w8, d0
00015580  bic      w8, w8, w8, asr #31
00015584  cmp      w8, #0x3ff
00015588  csel     w8, w8, w10, lo
0001558c  fcvtzs   w9, d1
00015590  bic      w9, w9, w9, asr #31
00015594  cmp      w9, #0x3ff
00015598  csel     w9, w9, w10, lo
0001559c  nop      
000155a0  adr      x10, #0x8118
000155a4  ldr      d0, [x10, w8, uxtw #3]
000155a8  ldr      d1, [x10, w9, uxtw #3]
000155ac  fcvtzs   w8, d0
000155b0  fcvtzs   w9, d1
000155b4  str      w8, [x3]
000155b8  str      w9, [x4]
000155bc  ldp      x29, x30, [sp], #0x10
000155c0  ret      
000155c4  adrp     x8, #0x1f000
000155c8  ldr      x8, [x8, #0x3d0]
000155cc  str      w0, [x8, #0x48]
000155d0  ret      
000155d4  sub      sp, sp, #0x150
000155d8  stp      x29, x30, [sp, #0x110]
000155dc  add      x29, sp, #0x110
000155e0  str      x28, [sp, #0x120]
000155e4  stp      x22, x21, [sp, #0x130]
000155e8  stp      x20, x19, [sp, #0x140]
000155ec  adrp     x19, #0x6000
000155f0  mrs      x21, tpidr_el0
000155f4  movi     v0.2d, #0000000000000000
000155f8  adrp     x0, #0x7000
000155fc  add      x19, x19, #0xc4d
00015600  ldr      x8, [x21, #0x28]
00015604  add      x0, x0, #0x8e3
00015608  add      x1, sp, #0x80
0001560c  mov      x2, x19
00015610  stur     x8, [x29, #-8]
00015614  stp      q0, q0, [sp, #0xe0]
00015618  stp      q0, q0, [sp, #0xc0]
0001561c  stp      q0, q0, [sp, #0xa0]
00015620  stp      q0, q0, [sp, #0x80]
00015624  stp      q0, q0, [sp, #0x60]
00015628  stp      q0, q0, [sp, #0x40]
0001562c  stp      q0, q0, [sp, #0x20]
00015630  stp      q0, q0, [sp]
00015634  bl       #0x1dc90
00015638  adrp     x0, #0x6000
0001563c  mov      x1, sp
00015640  add      x0, x0, #0x6f
00015644  mov      x2, x19
00015648  bl       #0x1dc90
0001564c  adrp     x22, #0x1f000
00015650  add      x0, sp, #0x80
00015654  ldr      x22, [x22, #0x3d0]
00015658  add      x1, x22, #0xac
0001565c  bl       #0x1dd90
00015660  cbz      w0, #0x15694
00015664  ldr      w8, [x22, #0xac]
00015668  mov      w10, #0x3030
0001566c  ldur     w9, [x22, #0xaf]
00015670  movk     w10, #0x30, lsl #16
00015674  eor      w8, w8, #0x30303030
00015678  eor      w9, w9, w10
0001567c  orr      w8, w8, w9
00015680  cbz      w8, #0x1569c
00015684  ldrh     w8, [sp]
00015688  cmp      w8, #0x30
0001568c  cset     w19, ne
00015690  b        #0x156a0
00015694  mov      w19, wzr
00015698  b        #0x156fc
0001569c  mov      w19, wzr
000156a0  add      x20, x22, #0xac
000156a4  adrp     x1, #0x6000
000156a8  adrp     x2, #0x7000
000156ac  adrp     x3, #0x7000
000156b0  add      x1, x1, #0xf96
000156b4  add      x2, x2, #0x28c
000156b8  add      x3, x3, #0x705
000156bc  add      x5, sp, #0x80
000156c0  mov      w0, #3
000156c4  mov      x4, x20
000156c8  bl       #0x1dac0
000156cc  movi     v0.2d, #0000000000000000
000156d0  add      x1, sp, #0x80
000156d4  mov      x0, x20
000156d8  mov      w2, #0x80
000156dc  stur     q0, [x22, #0xac]
000156e0  stur     q0, [x22, #0xbc]
000156e4  stur     q0, [x22, #0xcc]
000156e8  stur     q0, [x22, #0xdc]
000156ec  stur     q0, [x22, #0xec]
000156f0  stur     q0, [x22, #0xfc]
000156f4  stp      q0, q0, [x20, #0x60]
000156f8  bl       #0x1de00
000156fc  ldr      x8, [x21, #0x28]
00015700  ldur     x9, [x29, #-8]
00015704  cmp      x8, x9
00015708  b.ne     #0x15728
0001570c  mov      w0, w19
00015710  ldr      x28, [sp, #0x120]
00015714  ldp      x20, x19, [sp, #0x140]
00015718  ldp      x22, x21, [sp, #0x130]
0001571c  ldp      x29, x30, [sp, #0x110]
00015720  add      sp, sp, #0x150
00015724  ret      
00015728  bl       #0x1e020
0001572c  adrp     x8, #0x1f000
00015730  ldr      x8, [x8, #0x3d0]
00015734  ldr      w0, [x8, #0x48]
00015738  ret      
0001573c  adrp     x8, #0x1f000
00015740  ldr      x8, [x8, #0x3d0]
00015744  str      w0, [x8, #0x4c]
00015748  ret      
0001574c  adrp     x8, #0x1f000
00015750  ldr      x8, [x8, #0x3d0]
00015754  ldr      w0, [x8, #0x4c]
00015758  ret      
0001575c  adrp     x8, #0x1f000
00015760  ldr      x8, [x8, #0x3d0]
00015764  str      w0, [x8]
00015768  ret      
0001576c  adrp     x8, #0x1f000
00015770  ldr      x8, [x8, #0x3d0]
00015774  ldr      w0, [x8]
00015778  ret      
0001577c  adrp     x8, #0x1f000
00015780  ldr      x8, [x8, #0x3d0]
00015784  str      w0, [x8, #8]
00015788  ret      
0001578c  adrp     x8, #0x1f000
00015790  ldr      x8, [x8, #0x3d0]
00015794  ldr      w0, [x8, #8]
00015798  ret      
0001579c  adrp     x8, #0x1f000
000157a0  ldr      x8, [x8, #0x3d0]
000157a4  str      w0, [x8, #4]
000157a8  ret      
000157ac  adrp     x8, #0x1f000
000157b0  ldr      x8, [x8, #0x3d0]
000157b4  ldr      w0, [x8, #4]
000157b8  ret      
000157bc  adrp     x8, #0x1f000
000157c0  ldr      x8, [x8, #0x3d0]
000157c4  str      w0, [x8, #0xc]
000157c8  ret      
000157cc  adrp     x8, #0x1f000
000157d0  ldr      x8, [x8, #0x3d0]
000157d4  ldr      w0, [x8, #0xc]
000157d8  ret      
000157dc  adrp     x8, #0x1f000
000157e0  ldr      x8, [x8, #0x3d0]
000157e4  str      w0, [x8, #0x10]
000157e8  ret      
000157ec  adrp     x8, #0x1f000
000157f0  ldr      x8, [x8, #0x3d0]
000157f4  ldr      w0, [x8, #0x10]
000157f8  ret      
000157fc  adrp     x8, #0x1f000
00015800  ldr      x8, [x8, #0x3d8]
00015804  str      w0, [x8]
00015808  ret      
0001580c  adrp     x8, #0x1f000
00015810  ldr      x8, [x8, #0x3d8]
00015814  ldr      w0, [x8]
00015818  ret      
0001581c  adrp     x8, #0x1f000
00015820  ldr      x8, [x8, #0x3d8]
00015824  str      w0, [x8, #4]
00015828  ret      
0001582c  adrp     x8, #0x1f000
00015830  ldr      x8, [x8, #0x3d8]
00015834  ldr      w0, [x8, #4]
00015838  ret      
0001583c  adrp     x8, #0x1f000
00015840  ldr      x8, [x8, #0x3d8]
00015844  str      w0, [x8, #8]
00015848  ret      
0001584c  adrp     x8, #0x1f000
00015850  ldr      x8, [x8, #0x3d8]
00015854  ldr      w0, [x8, #8]
00015858  ret      
0001585c  adrp     x8, #0x1f000
00015860  ldr      x8, [x8, #0x3d8]
00015864  str      w0, [x8, #0xc]
00015868  ret      
0001586c  adrp     x8, #0x1f000
00015870  ldr      x8, [x8, #0x3d8]
00015874  ldr      w0, [x8, #0xc]
00015878  ret      
0001587c  adrp     x8, #0x1f000
00015880  cmp      w0, #2
00015884  mov      w9, #1
00015888  cset     w10, eq
0001588c  ldr      x8, [x8, #0x3d0]
00015890  stp      w0, w1, [x8, #0x1c]
00015894  str      w9, [x8, #0x24]
00015898  str      w10, [x8, #0x2c]
0001589c  ret      
000158a0  adrp     x8, #0x1f000
000158a4  ldr      x8, [x8, #0x3d0]
000158a8  ldr      w0, [x8, #0x1c]
000158ac  ret      
000158b0  adrp     x8, #0x1f000
000158b4  ldr      x8, [x8, #0x3d0]
000158b8  ldr      w0, [x8, #0x20]
000158bc  ret      
000158c0  adrp     x8, #0x1f000
000158c4  ldr      x8, [x8, #0x3d0]
000158c8  ldr      w0, [x8, #0x24]
000158cc  ret      
000158d0  adrp     x8, #0x1f000
000158d4  ldr      x8, [x8, #0x3d0]
000158d8  str      w0, [x8, #0x2c]
000158dc  ret      
000158e0  adrp     x8, #0x1f000
000158e4  ldr      x8, [x8, #0x3d0]
000158e8  ldr      w0, [x8, #0x2c]
000158ec  ret      
000158f0  adrp     x8, #0x1f000
000158f4  ldr      x8, [x8, #0x3d0]
000158f8  str      w0, [x8, #0x14]
000158fc  ret      
00015900  adrp     x8, #0x1f000
00015904  ldr      x8, [x8, #0x3d0]
00015908  ldr      w0, [x8, #0x14]
0001590c  ret      
00015910  adrp     x8, #0x1f000
00015914  ldr      x8, [x8, #0x3d0]
00015918  str      w0, [x8, #0x18]
0001591c  ret      
00015920  adrp     x8, #0x1f000
00015924  ldr      x8, [x8, #0x3d0]
00015928  ldr      w0, [x8, #0x18]
0001592c  ret      
00015930  adrp     x8, #0x1f000
00015934  ldr      x8, [x8, #0x3d0]
00015938  str      w0, [x8, #0x30]
0001593c  ret      
00015940  adrp     x8, #0x1f000
00015944  ldr      x8, [x8, #0x3d0]
00015948  ldr      w0, [x8, #0x30]
0001594c  ret      
00015950  adrp     x8, #0x1f000
00015954  ldr      x8, [x8, #0x3d0]
00015958  str      w0, [x8, #0x34]
0001595c  ret      
00015960  adrp     x8, #0x1f000
00015964  ldr      x8, [x8, #0x3d0]
00015968  ldr      w0, [x8, #0x34]
0001596c  ret      
00015970  adrp     x8, #0x1f000
00015974  ldr      x8, [x8, #0x3d0]
00015978  str      w0, [x8, #0x38]
0001597c  ret      
00015980  adrp     x8, #0x1f000
00015984  ldr      x8, [x8, #0x3d0]
00015988  ldr      w0, [x8, #0x38]
0001598c  ret      
00015990  adrp     x8, #0x1f000
00015994  cmp      w0, #3
00015998  ldr      x8, [x8, #0x3d0]
0001599c  b.eq     #0x159b4
000159a0  cmp      w0, #2
000159a4  b.ne     #0x159bc
000159a8  mov      w9, #0xa
000159ac  stp      w0, w9, [x8, #0x3c]
000159b0  ret      
000159b4  mov      w9, #0x64
000159b8  str      w9, [x8, #0x44]
000159bc  str      w0, [x8, #0x3c]
000159c0  ret      
000159c4  adrp     x8, #0x1f000
000159c8  ldr      x8, [x8, #0x3d0]
000159cc  str      w0, [x8, #0x40]
000159d0  ret      
000159d4  adrp     x8, #0x1f000
000159d8  ldr      x8, [x8, #0x3d0]
000159dc  str      w0, [x8, #0x44]
000159e0  ret      
000159e4  adrp     x8, #0x1f000
000159e8  ldr      x8, [x8, #0x3d0]
000159ec  ldr      w0, [x8, #0x3c]
000159f0  ret      
000159f4  adrp     x8, #0x1f000
000159f8  ldr      x8, [x8, #0x3d0]
000159fc  ldr      w0, [x8, #0x40]
00015a00  ret      
00015a04  adrp     x8, #0x1f000
00015a08  ldr      x8, [x8, #0x3d0]
00015a0c  ldr      w0, [x8, #0x44]
00015a10  ret      
00015a14  adrp     x8, #0x1f000
00015a18  ldr      x8, [x8, #0x3d0]
00015a1c  str      w0, [x8, #0x28]
00015a20  ret      
00015a24  adrp     x8, #0x1f000
00015a28  ldr      x8, [x8, #0x3d0]
00015a2c  ldr      w0, [x8, #0x28]
00015a30  ret      
00015a34  adrp     x8, #0x1f000
00015a38  ldr      x8, [x8, #0x3d0]
00015a3c  str      w0, [x8, #0x54]
00015a40  ret      
00015a44  adrp     x8, #0x1f000
00015a48  ldr      x8, [x8, #0x3d0]
00015a4c  ldr      w0, [x8, #0x54]
00015a50  ret      
00015a54  adrp     x8, #0x1f000
00015a58  ldr      x8, [x8, #0x3d0]
00015a5c  str      w0, [x8, #0x50]
00015a60  ret      
00015a64  adrp     x8, #0x1f000
00015a68  ldr      x8, [x8, #0x3d0]
00015a6c  ldr      w0, [x8, #0x50]
00015a70  ret      
00015a74  adrp     x8, #0x1f000
00015a78  ldr      x8, [x8, #0x3d0]
00015a7c  str      w0, [x8, #0x58]
00015a80  ret      
00015a84  adrp     x8, #0x1f000
00015a88  ldr      x8, [x8, #0x3d0]
00015a8c  ldr      w0, [x8, #0x58]
00015a90  ret      
00015a94  adrp     x8, #0x1f000
00015a98  ldr      x8, [x8, #0x3d0]
00015a9c  str      w0, [x8, #0x5c]
00015aa0  ret      
00015aa4  adrp     x8, #0x1f000
00015aa8  ldr      x8, [x8, #0x3d0]
00015aac  ldr      w0, [x8, #0x5c]
00015ab0  ret      
00015ab4  adrp     x8, #0x1f000
00015ab8  ldr      x8, [x8, #0x3d0]
00015abc  str      w0, [x8, #0x60]
00015ac0  ret      
00015ac4  adrp     x8, #0x1f000
00015ac8  ldr      x8, [x8, #0x3d0]
00015acc  ldr      w0, [x8, #0x60]
00015ad0  ret      
00015ad4  adrp     x8, #0x1f000
00015ad8  ldr      x8, [x8, #0x3d0]
00015adc  str      w0, [x8, #0x64]
00015ae0  ret      
00015ae4  adrp     x8, #0x1f000
00015ae8  ldr      x8, [x8, #0x3d0]
00015aec  ldr      w0, [x8, #0x64]
00015af0  ret      
00015af4  adrp     x8, #0x1f000
00015af8  ldr      x8, [x8, #0x3d0]
00015afc  ldr      w9, [x8, #0x58]
00015b00  str      w9, [x0]
00015b04  ldr      w9, [x8, #0x5c]
00015b08  str      w9, [x1]
00015b0c  ldr      w8, [x8, #0x60]
00015b10  str      w8, [x2]
00015b14  ret      
00015b18  adrp     x8, #0x1f000
00015b1c  mov      w10, #2
00015b20  ldr      x8, [x8, #0x3d0]
00015b24  ldr      w9, [x8, #0x58]
00015b28  str      w9, [x0]
00015b2c  ldr      w9, [x8, #0x5c]
00015b30  str      w9, [x1]
00015b34  ldr      w9, [x8, #0x60]
00015b38  str      w9, [x2]
00015b3c  ldr      w9, [x8, #0x50]
00015b40  str      w9, [x3]
00015b44  ldr      w9, [x8, #0x54]
00015b48  str      w9, [x4]
00015b4c  str      w10, [x5]
00015b50  ldr      w8, [x8, #0x64]
00015b54  str      w8, [x6]
00015b58  ret      
00015b5c  sub      sp, sp, #0xd0
00015b60  stp      x29, x30, [sp, #0x90]
00015b64  add      x29, sp, #0x90
00015b68  str      x23, [sp, #0xa0]
00015b6c  stp      x22, x21, [sp, #0xb0]
00015b70  stp      x20, x19, [sp, #0xc0]
00015b74  adrp     x22, #0x1f000
00015b78  mrs      x21, tpidr_el0
00015b7c  ldr      x8, [x21, #0x28]
00015b80  mov      w23, #2
00015b84  movk     w23, #0x1a00, lsl #16
00015b88  ldr      x22, [x22, #0x3d0]
00015b8c  stur     x8, [x29, #-8]
00015b90  ldr      w20, [x22, #0x5c]
00015b94  cmp      w20, #6
00015b98  ccmp     w20, w23, #4, ne
00015b9c  b.ne     #0x15c4c
00015ba0  mov      w19, wzr
00015ba4  cmp      w20, w23
00015ba8  b.ne     #0x15c5c
00015bac  movi     v0.2d, #0000000000000000
00015bb0  adrp     x0, #0x6000
00015bb4  adrp     x2, #0x6000
00015bb8  add      x0, x0, #0x19
00015bbc  add      x2, x2, #0xc4d
00015bc0  mov      x1, sp
00015bc4  stp      q0, q0, [sp, #0x60]
00015bc8  stp      q0, q0, [sp, #0x40]
00015bcc  stp      q0, q0, [sp, #0x20]
00015bd0  stp      q0, q0, [sp]
00015bd4  bl       #0x1dc90
00015bd8  mov      x0, sp
00015bdc  bl       #0x1dca0
00015be0  cmp      w0, #2
00015be4  b.ne     #0x15c64
00015be8  adrp     x0, #0x7000
00015bec  adrp     x2, #0x6000
00015bf0  add      x0, x0, #0xafb
00015bf4  add      x2, x2, #0xc4d
00015bf8  mov      x1, sp
00015bfc  bl       #0x1dc90
00015c00  ldr      w8, [sp]
00015c04  mov      w9, #0x3244
00015c08  movk     w9, #0x50, lsl #16
00015c0c  cmp      w8, w9
00015c10  b.ne     #0x15c64
00015c14  adrp     x1, #0x6000
00015c18  adrp     x2, #0x6000
00015c1c  adrp     x3, #0x6000
00015c20  add      x1, x1, #0xf96
00015c24  add      x2, x2, #0x593
00015c28  add      x3, x3, #0x7b6
00015c2c  mov      w0, #6
00015c30  bl       #0x1dac0
00015c34  bl       #0x1ddb0
00015c38  mov      w20, w0
00015c3c  cmp      w19, #1
00015c40  b.ne     #0x15d18
00015c44  mov      w0, wzr
00015c48  b        #0x15c78
00015c4c  bl       #0x1dda0
00015c50  mov      w19, w0
00015c54  cmp      w20, w23
00015c58  b.eq     #0x15bac
00015c5c  cmp      w19, #1
00015c60  b.ne     #0x15c70
00015c64  mov      w20, wzr
00015c68  mov      w0, wzr
00015c6c  b        #0x15c78
00015c70  bl       #0x1ddc0
00015c74  mov      w20, wzr
00015c78  stp      w19, w0, [x22]
00015c7c  adrp     x19, #0x6000
00015c80  movi     v0.2d, #0000000000000000
00015c84  adrp     x0, #0x6000
00015c88  add      x19, x19, #0xc4d
00015c8c  add      x0, x0, #0x2bf
00015c90  mov      x1, sp
00015c94  mov      x2, x19
00015c98  str      w20, [x22, #8]
00015c9c  stp      q0, q0, [sp, #0x60]
00015ca0  stp      q0, q0, [sp, #0x40]
00015ca4  stp      q0, q0, [sp, #0x20]
00015ca8  stp      q0, q0, [sp]
00015cac  bl       #0x1dc90
00015cb0  movi     v0.2d, #0000000000000000
00015cb4  adrp     x0, #0x6000
00015cb8  add      x0, x0, #0x19
00015cbc  mov      x1, sp
00015cc0  mov      x2, x19
00015cc4  str      xzr, [x22, #0x68]
00015cc8  stp      q0, q0, [sp, #0x60]
00015ccc  stp      q0, q0, [sp, #0x40]
00015cd0  stp      q0, q0, [sp, #0x20]
00015cd4  stp      q0, q0, [sp]
00015cd8  bl       #0x1dc90
00015cdc  mov      x0, sp
00015ce0  bl       #0x1dca0
00015ce4  cmp      w0, #2
00015ce8  cset     w8, eq
00015cec  str      w8, [x22, #0x30]
00015cf0  ldr      x8, [x21, #0x28]
00015cf4  ldur     x9, [x29, #-8]
00015cf8  cmp      x8, x9
00015cfc  b.ne     #0x15d28
00015d00  ldp      x20, x19, [sp, #0xc0]
00015d04  ldp      x22, x21, [sp, #0xb0]
00015d08  ldp      x29, x30, [sp, #0x90]
00015d0c  ldr      x23, [sp, #0xa0]
00015d10  add      sp, sp, #0xd0
00015d14  ret      
00015d18  cmp      w20, #1
00015d1c  b.ne     #0x15c64
00015d20  bl       #0x1ddc0
00015d24  b        #0x15c78
00015d28  bl       #0x1e020
00015d2c  adrp     x8, #0x1f000
00015d30  ldr      x8, [x8, #0x3d0]
00015d34  strb     w0, [x8, #0x74]
00015d38  ret      
00015d3c  adrp     x8, #0x1f000
00015d40  ldr      x8, [x8, #0x3d0]
00015d44  ldrb     w0, [x8, #0x74]
00015d48  ret      
00015d4c  adrp     x8, #0x1f000
00015d50  ldr      x8, [x8, #0x3d0]
00015d54  strb     w0, [x8, #0x75]
00015d58  ret      
00015d5c  adrp     x8, #0x1f000
00015d60  ldr      x8, [x8, #0x3d0]
00015d64  ldrb     w0, [x8, #0x75]
00015d68  ret      
00015d6c  adrp     x8, #0x1f000
00015d70  ldr      x8, [x8, #0x3d0]
00015d74  ldr      w9, [x8, #0x28]
00015d78  cmp      w9, #1
00015d7c  b.ne     #0x15d88
00015d80  mov      w0, #1
00015d84  ret      
00015d88  ldrb     w9, [x8, #0x75]
00015d8c  ldrb     w10, [x8, #0x74]
00015d90  ldr      w8, [x8, #0x2c]
00015d94  cmp      w9, #0
00015d98  cset     w9, ne
00015d9c  cmp      w10, #0
00015da0  cset     w10, ne
00015da4  cmp      w8, #1
00015da8  cset     w8, ne
00015dac  and      w8, w8, w10
00015db0  and      w0, w8, w9
00015db4  ret      
00015db8  sub      sp, sp, #0xc0
00015dbc  stp      x29, x30, [sp, #0x90]
00015dc0  add      x29, sp, #0x90
00015dc4  str      x21, [sp, #0xa0]
00015dc8  stp      x20, x19, [sp, #0xb0]
00015dcc  adrp     x8, #0x1f000
00015dd0  mrs      x20, tpidr_el0
00015dd4  ldr      x9, [x20, #0x28]
00015dd8  ldr      x8, [x8, #0x3d0]
00015ddc  stur     x9, [x29, #-8]
00015de0  ldp      w21, w9, [x8, #4]
00015de4  ldr      w10, [x8, #0x5c]
00015de8  ldr      w11, [x8, #0x14]
00015dec  cmp      w9, #0
00015df0  ldr      w9, [x8]
00015df4  cset     w19, ne
00015df8  cbnz     w9, #0x15e04
00015dfc  cmp      w11, #1
00015e00  b.eq     #0x15e20
00015e04  ldr      w12, [x8, #0x34]
00015e08  cbnz     w12, #0x15e14
00015e0c  cmp      w11, #1
00015e10  b.eq     #0x15e20
00015e14  cbnz     w21, #0x15e6c
00015e18  cmp      w11, #1
00015e1c  b.ne     #0x15e6c
00015e20  adrp     x1, #0x6000
00015e24  adrp     x2, #0x6000
00015e28  add      x1, x1, #0xf96
00015e2c  add      x2, x2, #0xe9
00015e30  adrp     x3, #0x7000
00015e34  mov      w0, #3
00015e38  add      x3, x3, #0x9ee
00015e3c  bl       #0x1dac0
00015e40  mov      w19, wzr
00015e44  ldr      x8, [x20, #0x28]
00015e48  ldur     x9, [x29, #-8]
00015e4c  cmp      x8, x9
00015e50  b.ne     #0x15fd8
00015e54  mov      w0, w19
00015e58  ldr      x21, [sp, #0xa0]
00015e5c  ldp      x20, x19, [sp, #0xb0]
00015e60  ldp      x29, x30, [sp, #0x90]
00015e64  add      sp, sp, #0xc0
00015e68  ret      
00015e6c  mov      w11, #2
00015e70  movk     w11, #0x1a00, lsl #16
00015e74  cmp      w10, w11
00015e78  b.ne     #0x15f28
00015e7c  adrp     x1, #0x6000
00015e80  adrp     x2, #0x7000
00015e84  adrp     x3, #0x7000
00015e88  add      x1, x1, #0xf96
00015e8c  add      x2, x2, #0xae1
00015e90  add      x3, x3, #0x9ee
00015e94  mov      w0, #3
00015e98  bl       #0x1dac0
00015e9c  movi     v0.2d, #0000000000000000
00015ea0  adrp     x0, #0x6000
00015ea4  adrp     x2, #0x6000
00015ea8  add      x0, x0, #0x19
00015eac  add      x2, x2, #0xc4d
00015eb0  mov      x1, sp
00015eb4  stp      q0, q0, [sp, #0x60]
00015eb8  stp      q0, q0, [sp, #0x40]
00015ebc  stp      q0, q0, [sp, #0x20]
00015ec0  stp      q0, q0, [sp]
00015ec4  bl       #0x1dc90
00015ec8  mov      x0, sp
00015ecc  bl       #0x1dca0
00015ed0  cmp      w0, #2
00015ed4  b.ne     #0x15e40
00015ed8  adrp     x0, #0x7000
00015edc  adrp     x2, #0x6000
00015ee0  add      x0, x0, #0xafb
00015ee4  add      x2, x2, #0xc4d
00015ee8  mov      x1, sp
00015eec  bl       #0x1dc90
00015ef0  ldr      w8, [sp]
00015ef4  mov      w9, #0x3244
00015ef8  movk     w9, #0x50, lsl #16
00015efc  cmp      w8, w9
00015f00  b.ne     #0x15e40
00015f04  adrp     x1, #0x6000
00015f08  adrp     x2, #0x6000
00015f0c  adrp     x3, #0x6000
00015f10  add      x1, x1, #0xf96
00015f14  add      x2, x2, #0x593
00015f18  add      x3, x3, #0x7b6
00015f1c  mov      w0, #6
00015f20  bl       #0x1dac0
00015f24  b        #0x15e44
00015f28  cbnz     w9, #0x15f58
00015f2c  cbnz     w21, #0x15f58
00015f30  ldr      w8, [x8, #0x58]
00015f34  mov      w9, #0x7701
00015f38  movk     w9, #1, lsl #16
00015f3c  cmp      w8, w9
00015f40  b.lt     #0x15f58
00015f44  adrp     x1, #0x6000
00015f48  adrp     x2, #0x5000
00015f4c  add      x1, x1, #0xf96
00015f50  add      x2, x2, #0xfe9
00015f54  b        #0x15e30
00015f58  movi     v0.2d, #0000000000000000
00015f5c  adrp     x0, #0x7000
00015f60  adrp     x2, #0x6000
00015f64  add      x0, x0, #0x899
00015f68  add      x2, x2, #0x4b1
00015f6c  mov      x1, sp
00015f70  stp      q0, q0, [sp, #0x60]
00015f74  stp      q0, q0, [sp, #0x40]
00015f78  stp      q0, q0, [sp, #0x20]
00015f7c  stp      q0, q0, [sp]
00015f80  bl       #0x1dc90
00015f84  cbz      w21, #0x15fb0
00015f88  adrp     x1, #0x6000
00015f8c  adrp     x2, #0x7000
00015f90  adrp     x3, #0x7000
00015f94  add      x1, x1, #0xf96
00015f98  add      x2, x2, #0x7ac
00015f9c  add      x3, x3, #0x9ee
00015fa0  mov      w0, #6
00015fa4  bl       #0x1dac0
00015fa8  mov      w19, #1
00015fac  b        #0x15e44
00015fb0  bl       #0x1dde0
00015fb4  cmp      w0, #1
00015fb8  b.ne     #0x15fd0
00015fbc  adrp     x1, #0x6000
00015fc0  adrp     x2, #0x6000
00015fc4  add      x1, x1, #0xf96
00015fc8  add      x2, x2, #0xf68
00015fcc  b        #0x15e30
00015fd0  mov      w19, #1
00015fd4  b        #0x15e44
00015fd8  bl       #0x1e020
00015fdc  sub      sp, sp, #0xb0
00015fe0  stp      x29, x30, [sp, #0x90]
00015fe4  add      x29, sp, #0x90
00015fe8  stp      x20, x19, [sp, #0xa0]
00015fec  mrs      x20, tpidr_el0
00015ff0  adrp     x0, #0x6000
00015ff4  movi     v0.2d, #0000000000000000
00015ff8  adrp     x2, #0x6000
00015ffc  ldr      x8, [x20, #0x28]
00016000  add      x0, x0, #0x2bf
00016004  add      x2, x2, #0xc4d
00016008  mov      x1, sp
0001600c  mov      w19, #0x5888
00016010  stur     x8, [x29, #-8]
00016014  movk     w19, #1, lsl #16
00016018  stp      q0, q0, [sp, #0x60]
0001601c  stp      q0, q0, [sp, #0x40]
00016020  stp      q0, q0, [sp, #0x20]
00016024  stp      q0, q0, [sp]
00016028  bl       #0x1dc90
0001602c  mov      x0, sp
00016030  bl       #0x1dca0
00016034  cmp      w0, #3
00016038  b.hi     #0x16140
0001603c  adrp     x8, #0x1f000
00016040  adrp     x10, #0x8000
00016044  mov      w9, w0
00016048  add      x10, x10, #0x8e
0001604c  ldr      x8, [x8, #0x3d0]
00016050  ldr      w8, [x8, #0x58]
00016054  adr      x11, #0x16064
00016058  ldrb     w12, [x10, x9]
0001605c  add      x11, x11, x12, lsl #2
00016060  br       x11
00016064  mov      w9, #0x25f1
00016068  mov      w10, #0xf8dc
0001606c  movk     w9, #0xd3be, lsl #16
00016070  movk     w10, #2, lsl #16
00016074  madd     w8, w8, w9, w10
00016078  mov      w9, #0x7c6f
0001607c  movk     w9, #1, lsl #16
00016080  ror      w8, w8, #2
00016084  cmp      w8, w9
00016088  mov      w8, #0x7700
0001608c  movk     w8, #1, lsl #16
00016090  csel     w19, w19, w8, lo
00016094  b        #0x16140
00016098  mov      w9, #0x25f1
0001609c  mov      w10, #0xf8dc
000160a0  movk     w9, #0xd3be, lsl #16
000160a4  movk     w10, #2, lsl #16
000160a8  madd     w8, w8, w9, w10
000160ac  mov      w9, #0x7c6f
000160b0  movk     w9, #1, lsl #16
000160b4  ror      w8, w8, #2
000160b8  cmp      w8, w9
000160bc  mov      w8, #0xdc00
000160c0  mov      w9, #0x6220
000160c4  movk     w8, #5, lsl #16
000160c8  movk     w9, #5, lsl #16
000160cc  b        #0x1613c
000160d0  mov      w9, #0x25f1
000160d4  mov      w10, #0xf8dc
000160d8  movk     w9, #0xd3be, lsl #16
000160dc  movk     w10, #2, lsl #16
000160e0  madd     w8, w8, w9, w10
000160e4  mov      w9, #0x7c6f
000160e8  movk     w9, #1, lsl #16
000160ec  ror      w8, w8, #2
000160f0  cmp      w8, w9
000160f4  mov      w8, #0xb800
000160f8  mov      w9, #0xc440
000160fc  movk     w8, #0xb, lsl #16
00016100  movk     w9, #0xa, lsl #16
00016104  b        #0x1613c
00016108  mov      w9, #0x25f1
0001610c  mov      w10, #0xf8dc
00016110  movk     w9, #0xd3be, lsl #16
00016114  movk     w10, #2, lsl #16
00016118  madd     w8, w8, w9, w10
0001611c  mov      w9, #0x7c6f
00016120  movk     w9, #1, lsl #16
00016124  ror      w8, w8, #2
00016128  cmp      w8, w9
0001612c  mov      w8, #0xee00
00016130  mov      w9, #0xb110
00016134  movk     w8, #2, lsl #16
00016138  movk     w9, #2, lsl #16
0001613c  csel     w19, w9, w8, lo
00016140  ldr      x8, [x20, #0x28]
00016144  ldur     x9, [x29, #-8]
00016148  cmp      x8, x9
0001614c  b.ne     #0x16164
00016150  mov      w0, w19
00016154  ldp      x20, x19, [sp, #0xa0]
00016158  ldp      x29, x30, [sp, #0x90]
0001615c  add      sp, sp, #0xb0
00016160  ret      
00016164  bl       #0x1e020
00016168  sub      sp, sp, #0x110
0001616c  stp      x29, x30, [sp, #0xb0]
00016170  add      x29, sp, #0xb0
00016174  stp      x28, x27, [sp, #0xc0]
00016178  stp      x26, x25, [sp, #0xd0]
0001617c  stp      x24, x23, [sp, #0xe0]
00016180  stp      x22, x21, [sp, #0xf0]
00016184  stp      x20, x19, [sp, #0x100]
00016188  adrp     x25, #0x1f000
0001618c  mrs      x24, tpidr_el0
00016190  ldr      x8, [x24, #0x28]
00016194  mov      w28, #0x5888
00016198  movk     w28, #1, lsl #16
0001619c  ldr      x25, [x25, #0x3d0]
000161a0  stur     x8, [x29, #-0x10]
000161a4  ldp      w26, w21, [x25, #0x58]
000161a8  ldp      w22, w20, [x25]
000161ac  ldrb     w27, [x25, #0x74]
000161b0  mov      w19, w26
000161b4  bl       #0x1ddd0
000161b8  mov      w23, w0
000161bc  adrp     x0, #0x6000
000161c0  movi     v0.2d, #0000000000000000
000161c4  adrp     x2, #0x6000
000161c8  add      x0, x0, #0x2bf
000161cc  add      x2, x2, #0xc4d
000161d0  add      x1, sp, #0x20
000161d4  stp      q0, q0, [sp, #0x80]
000161d8  stp      q0, q0, [sp, #0x60]
000161dc  stp      q0, q0, [sp, #0x40]
000161e0  stp      q0, q0, [sp, #0x20]
000161e4  bl       #0x1dc90
000161e8  add      x0, sp, #0x20
000161ec  bl       #0x1dca0
000161f0  cmp      w0, #3
000161f4  str      w26, [sp, #0x1c]
000161f8  b.hi     #0x162f8
000161fc  adrp     x10, #0x8000
00016200  mov      w9, w0
00016204  add      x10, x10, #0x8e
00016208  ldr      w8, [x25, #0x58]
0001620c  adr      x11, #0x1621c
00016210  ldrb     w12, [x10, x9]
00016214  add      x11, x11, x12, lsl #2
00016218  br       x11
0001621c  mov      w9, #0x25f1
00016220  mov      w10, #0xf8dc
00016224  movk     w9, #0xd3be, lsl #16
00016228  movk     w10, #2, lsl #16
0001622c  madd     w8, w8, w9, w10
00016230  mov      w9, #0x7c6f
00016234  movk     w9, #1, lsl #16
00016238  ror      w8, w8, #2
0001623c  cmp      w8, w9
00016240  mov      w8, #0x7700
00016244  movk     w8, #1, lsl #16
00016248  csel     w28, w28, w8, lo
0001624c  b        #0x162f8
00016250  mov      w9, #0x25f1
00016254  mov      w10, #0xf8dc
00016258  movk     w9, #0xd3be, lsl #16
0001625c  movk     w10, #2, lsl #16
00016260  madd     w8, w8, w9, w10
00016264  mov      w9, #0x7c6f
00016268  movk     w9, #1, lsl #16
0001626c  ror      w8, w8, #2
00016270  cmp      w8, w9
00016274  mov      w8, #0xdc00
00016278  mov      w9, #0x6220
0001627c  movk     w8, #5, lsl #16
00016280  movk     w9, #5, lsl #16
00016284  b        #0x162f4
00016288  mov      w9, #0x25f1
0001628c  mov      w10, #0xf8dc
00016290  movk     w9, #0xd3be, lsl #16
00016294  movk     w10, #2, lsl #16
00016298  madd     w8, w8, w9, w10
0001629c  mov      w9, #0x7c6f
000162a0  movk     w9, #1, lsl #16
000162a4  ror      w8, w8, #2
000162a8  cmp      w8, w9
000162ac  mov      w8, #0xb800
000162b0  mov      w9, #0xc440
000162b4  movk     w8, #0xb, lsl #16
000162b8  movk     w9, #0xa, lsl #16
000162bc  b        #0x162f4
000162c0  mov      w9, #0x25f1
000162c4  mov      w10, #0xf8dc
000162c8  movk     w9, #0xd3be, lsl #16
000162cc  movk     w10, #2, lsl #16
000162d0  madd     w8, w8, w9, w10
000162d4  mov      w9, #0x7c6f
000162d8  movk     w9, #1, lsl #16
000162dc  ror      w8, w8, #2
000162e0  cmp      w8, w9
000162e4  mov      w8, #0xee00
000162e8  mov      w9, #0xb110
000162ec  movk     w8, #2, lsl #16
000162f0  movk     w9, #2, lsl #16
000162f4  csel     w28, w9, w8, lo
000162f8  adrp     x1, #0x6000
000162fc  adrp     x2, #0x6000
00016300  adrp     x3, #0x7000
00016304  and      w8, w23, #1
00016308  add      x1, x1, #0xf96
0001630c  add      x2, x2, #0x1a4
00016310  add      x3, x3, #0x7ca
00016314  mov      w0, #3
00016318  mov      w4, w21
0001631c  mov      w5, w19
00016320  mov      w6, w22
00016324  mov      w7, w20
00016328  str      w8, [sp, #8]
0001632c  mov      w26, #3
00016330  str      w28, [sp, #0x10]
00016334  str      w27, [sp]
00016338  bl       #0x1dac0
0001633c  tbz      w23, #0, #0x16358
00016340  cmp      w22, #1
00016344  b.ne     #0x1639c
00016348  mov      w8, #2
0001634c  mov      w19, w28
00016350  movk     w8, #0x1a00, lsl #16
00016354  b        #0x16368
00016358  mov      w8, #2
0001635c  movk     w8, #0x1a00, lsl #16
00016360  cmp      w21, w8
00016364  csel     w8, w21, w26, eq
00016368  stp      w19, w8, [x25, #0x50]
0001636c  ldr      x8, [x24, #0x28]
00016370  ldur     x9, [x29, #-0x10]
00016374  cmp      x8, x9
00016378  b.ne     #0x163e4
0001637c  ldp      x20, x19, [sp, #0x100]
00016380  ldp      x22, x21, [sp, #0xf0]
00016384  ldp      x24, x23, [sp, #0xe0]
00016388  ldp      x26, x25, [sp, #0xd0]
0001638c  ldp      x28, x27, [sp, #0xc0]
00016390  ldp      x29, x30, [sp, #0xb0]
00016394  add      sp, sp, #0x110
00016398  ret      
0001639c  mov      w8, #3
000163a0  cbz      w27, #0x16368
000163a4  cbnz     w20, #0x16368
000163a8  mov      w19, #0x6220
000163ac  ldr      w10, [sp, #0x1c]
000163b0  mov      w8, #3
000163b4  movk     w19, #5, lsl #16
000163b8  mov      w9, #0xac44
000163bc  cmp      w10, w9
000163c0  b.eq     #0x16368
000163c4  mov      w9, #0x5888
000163c8  movk     w9, #1, lsl #16
000163cc  cmp      w10, w9
000163d0  b.eq     #0x16368
000163d4  mov      w19, #0xdc00
000163d8  mov      w8, #3
000163dc  movk     w19, #5, lsl #16
000163e0  b        #0x16368
000163e4  bl       #0x1e020
000163e8  adrp     x8, #0x1f000
000163ec  ldr      x8, [x8, #0x3d0]
000163f0  ldr      w0, [x8, #0x68]
000163f4  ret      
000163f8  adrp     x8, #0x1f000
000163fc  ldr      x8, [x8, #0x3d0]
00016400  ldr      w0, [x8, #0x70]
00016404  ret      
00016408  adrp     x8, #0x1f000
0001640c  ldr      x8, [x8, #0x3d0]
00016410  str      w0, [x8, #0x70]
00016414  ret      
00016418  adrp     x8, #0x1f000
0001641c  ldr      x8, [x8, #0x3d0]
00016420  ldr      w0, [x8, #0x78]
00016424  ret      
00016428  adrp     x8, #0x1f000
0001642c  ldr      x8, [x8, #0x3d0]
00016430  str      w0, [x8, #0x78]
00016434  ret      
00016438  adrp     x8, #0x1f000
0001643c  ldr      x8, [x8, #0x3d0]
00016440  ldr      w0, [x8, #0x7c]
00016444  ret      
00016448  adrp     x8, #0x1f000
0001644c  ldr      x8, [x8, #0x3d0]
00016450  str      w0, [x8, #0x7c]
00016454  ret      
00016458  adrp     x8, #0x1f000
0001645c  ldr      x8, [x8, #0x3d0]
00016460  ldr      w0, [x8, #0x80]
00016464  ret      
00016468  adrp     x8, #0x1f000
0001646c  ldr      x8, [x8, #0x3d0]
00016470  str      w0, [x8, #0x80]
00016474  ret      
00016478  adrp     x8, #0x1f000
0001647c  ldr      x8, [x8, #0x3d0]
00016480  ldr      w0, [x8, #0x84]
00016484  ret      
00016488  adrp     x8, #0x1f000
0001648c  ldr      x8, [x8, #0x3d0]
00016490  str      w0, [x8, #0x84]
00016494  ret      
00016498  adrp     x8, #0x1f000
0001649c  ldr      x8, [x8, #0x3d0]
000164a0  ldr      w0, [x8, #0x88]
000164a4  ret      
000164a8  adrp     x8, #0x1f000
000164ac  ldr      x8, [x8, #0x3d0]
000164b0  str      w0, [x8, #0x88]
000164b4  ret      
000164b8  adrp     x8, #0x1f000
000164bc  ldr      x8, [x8, #0x3d0]
000164c0  ldr      w0, [x8, #0x8c]
000164c4  ret      
000164c8  adrp     x8, #0x1f000
000164cc  ldr      x8, [x8, #0x3d0]
000164d0  str      w0, [x8, #0x8c]
000164d4  ret      
000164d8  adrp     x8, #0x1f000
000164dc  ldr      x8, [x8, #0x3d0]
000164e0  str      w0, [x8, #0x90]
000164e4  ret      
000164e8  adrp     x8, #0x1f000
000164ec  ldr      x8, [x8, #0x3d0]
000164f0  ldr      w0, [x8, #0x90]
000164f4  ret      
000164f8  adrp     x8, #0x1f000
000164fc  ldr      x8, [x8, #0x3d0]
00016500  str      w0, [x8, #0x94]
00016504  ret      
00016508  adrp     x8, #0x1f000
0001650c  ldr      x8, [x8, #0x3d0]
00016510  ldr      w0, [x8, #0x94]
00016514  ret      
00016518  adrp     x8, #0x1f000
0001651c  ldr      x8, [x8, #0x3d0]
00016520  str      w0, [x8, #0x98]
00016524  ret      
00016528  adrp     x8, #0x1f000
0001652c  ldr      x8, [x8, #0x3d0]
00016530  ldr      w8, [x8, #0x98]
00016534  cmp      w8, #0
00016538  cset     w0, ne
0001653c  ret      
00016540  adrp     x8, #0x1f000
00016544  ldr      x8, [x8, #0x3d0]
00016548  str      w0, [x8, #0x9c]
0001654c  ret      
00016550  adrp     x8, #0x1f000
00016554  ldr      x8, [x8, #0x3d0]
00016558  ldr      w8, [x8, #0x9c]
0001655c  cmp      w8, #0
00016560  cset     w0, ne
00016564  ret      
00016568  adrp     x8, #0x1f000
0001656c  ldr      x8, [x8, #0x3d0]
00016570  ldr      w0, [x8, #0xa0]
00016574  ret      
00016578  adrp     x8, #0x1f000
0001657c  ldr      x8, [x8, #0x3d0]
00016580  str      w0, [x8, #0xa0]
00016584  ret      
00016588  sub      sp, sp, #0x180
0001658c  stp      x29, x30, [sp, #0x120]
00016590  add      x29, sp, #0x120
00016594  stp      x28, x27, [sp, #0x130]
00016598  stp      x26, x25, [sp, #0x140]
0001659c  stp      x24, x23, [sp, #0x150]
000165a0  stp      x22, x21, [sp, #0x160]
000165a4  stp      x20, x19, [sp, #0x170]
000165a8  stp      w0, w1, [sp, #8]
000165ac  mrs      x26, tpidr_el0
000165b0  movi     v0.2d, #0000000000000000
000165b4  adrp     x0, #0x6000
000165b8  adrp     x2, #0x6000
000165bc  ldr      x8, [x26, #0x28]
000165c0  add      x0, x0, #0x5cf
000165c4  add      x2, x2, #0xc4d
000165c8  add      x1, sp, #0x10
000165cc  stur     x8, [x29, #-0x10]
000165d0  stp      q0, q0, [sp, #0x70]
000165d4  stp      q0, q0, [sp, #0x50]
000165d8  stp      q0, q0, [sp, #0x30]
000165dc  stp      q0, q0, [sp, #0x10]
000165e0  bl       #0x1dc90
000165e4  add      x0, sp, #0x10
000165e8  bl       #0x1dca0
000165ec  mov      w22, w0
000165f0  cbz      w0, #0x16614
000165f4  adrp     x1, #0x6000
000165f8  adrp     x2, #0x7000
000165fc  adrp     x3, #0x7000
00016600  add      x1, x1, #0xf96
00016604  add      x2, x2, #0x43c
00016608  add      x3, x3, #0x6be
0001660c  mov      w0, #3
00016610  bl       #0x1dac0
00016614  adrp     x0, #0x6000
00016618  adrp     x2, #0x6000
0001661c  add      x0, x0, #0x19
00016620  add      x2, x2, #0xc4d
00016624  add      x1, sp, #0x10
00016628  bl       #0x1dc90
0001662c  add      x0, sp, #0x10
00016630  bl       #0x1dca0
00016634  mov      w21, w0
00016638  cmp      w0, #2
0001663c  b.ne     #0x1666c
00016640  adrp     x0, #0x7000
00016644  adrp     x2, #0x6000
00016648  add      x0, x0, #0xafb
0001664c  add      x2, x2, #0xc4d
00016650  add      x1, sp, #0x10
00016654  bl       #0x1dc90
00016658  ldr      w8, [sp, #0x10]
0001665c  mov      w9, #0x3244
00016660  movk     w9, #0x50, lsl #16
00016664  cmp      w8, w9
00016668  b.eq     #0x167f4
0001666c  mov      w27, wzr
00016670  mov      w28, #1
00016674  adrp     x23, #0x7000
00016678  adrp     x24, #0x6000
0001667c  movi     v0.2d, #0000000000000000
00016680  add      x23, x23, #0x2f1
00016684  add      x24, x24, #0xbb8
00016688  add      x1, sp, #0x90
0001668c  mov      x0, x23
00016690  mov      x2, x24
00016694  stp      q0, q0, [sp, #0xf0]
00016698  stp      q0, q0, [sp, #0xd0]
0001669c  stp      q0, q0, [sp, #0xb0]
000166a0  stp      q0, q0, [sp, #0x90]
000166a4  bl       #0x1dc90
000166a8  ldr      w8, [sp, #0x90]
000166ac  mov      w10, #0x3241
000166b0  ldrb     w9, [sp, #0x94]
000166b4  movk     w10, #0x5044, lsl #16
000166b8  movi     v0.2d, #0000000000000000
000166bc  add      x1, sp, #0x90
000166c0  eor      w8, w8, w10
000166c4  mov      x0, x23
000166c8  mov      x2, x24
000166cc  orr      w8, w8, w9
000166d0  cmp      w8, #0
000166d4  stp      q0, q0, [sp, #0xf0]
000166d8  cset     w19, ne
000166dc  stp      q0, q0, [sp, #0xd0]
000166e0  stp      q0, q0, [sp, #0xb0]
000166e4  stp      q0, q0, [sp, #0x90]
000166e8  bl       #0x1dc90
000166ec  adrp     x25, #0x6000
000166f0  ldr      w8, [sp, #0x90]
000166f4  adrp     x0, #0x7000
000166f8  add      x25, x25, #0xc4d
000166fc  mov      w9, #0x5355
00016700  add      x0, x0, #0xb8e
00016704  add      x1, sp, #0x10
00016708  mov      x2, x25
0001670c  movk     w9, #0x42, lsl #16
00016710  cmp      w8, w9
00016714  cset     w20, ne
00016718  bl       #0x1dc90
0001671c  add      x0, sp, #0x10
00016720  bl       #0x1dca0
00016724  mov      w23, w0
00016728  adrp     x0, #0x7000
0001672c  add      x0, x0, #0xc2
00016730  add      x1, sp, #0x10
00016734  mov      x2, x25
00016738  bl       #0x1dc90
0001673c  add      x0, sp, #0x10
00016740  bl       #0x1dca0
00016744  mov      w24, w0
00016748  adrp     x0, #0x6000
0001674c  add      x0, x0, #0xb02
00016750  add      x1, sp, #0x10
00016754  mov      x2, x25
00016758  bl       #0x1dc90
0001675c  add      x0, sp, #0x10
00016760  bl       #0x1dca0
00016764  mov      w8, w0
00016768  cmp      w22, #1
0001676c  b.ne     #0x167b0
00016770  cbz      w28, #0x167b0
00016774  cbz      w19, #0x167b0
00016778  cbz      w20, #0x167b0
0001677c  mov      w0, #1
00016780  ldr      x8, [x26, #0x28]
00016784  ldur     x9, [x29, #-0x10]
00016788  cmp      x8, x9
0001678c  b.ne     #0x168cc
00016790  ldp      x20, x19, [sp, #0x170]
00016794  ldp      x22, x21, [sp, #0x160]
00016798  ldp      x24, x23, [sp, #0x150]
0001679c  ldp      x26, x25, [sp, #0x140]
000167a0  ldp      x28, x27, [sp, #0x130]
000167a4  ldp      x29, x30, [sp, #0x120]
000167a8  add      sp, sp, #0x180
000167ac  ret      
000167b0  cmp      w24, #1
000167b4  mov      w9, #2
000167b8  ccmp     w23, #1, #0, eq
000167bc  mov      w10, #4
000167c0  csel     w9, w10, w9, eq
000167c4  cmp      w23, #1
000167c8  mov      w10, #3
000167cc  csel     w0, w9, w10, eq
000167d0  b.eq     #0x16780
000167d4  cmp      w24, #1
000167d8  b.eq     #0x16780
000167dc  cmp      w8, #1
000167e0  cset     w8, eq
000167e4  orr      w8, w27, w8
000167e8  tbz      w8, #0, #0x16820
000167ec  mov      w0, #6
000167f0  b        #0x16780
000167f4  adrp     x1, #0x6000
000167f8  adrp     x2, #0x6000
000167fc  adrp     x3, #0x7000
00016800  add      x1, x1, #0xf96
00016804  add      x2, x2, #0x779
00016808  add      x3, x3, #0x6be
0001680c  mov      w0, #3
00016810  bl       #0x1dac0
00016814  mov      w28, wzr
00016818  mov      w27, #1
0001681c  b        #0x16674
00016820  cmp      w21, #2
00016824  b.ne     #0x16844
00016828  ldr      w9, [sp, #0xc]
0001682c  mov      w8, #2
00016830  movk     w8, #0x1a00, lsl #16
00016834  cmp      w9, w8
00016838  mov      w8, #7
0001683c  cinc     w0, w8, ne
00016840  b        #0x16780
00016844  ldr      w9, [sp, #0xc]
00016848  mov      w0, #7
0001684c  mov      w8, #2
00016850  movk     w8, #0x1a00, lsl #16
00016854  cmp      w9, w8
00016858  b.eq     #0x16780
0001685c  cbz      w19, #0x16780
00016860  cbz      w20, #0x16780
00016864  ldr      w9, [sp, #8]
00016868  mov      w0, #5
0001686c  mov      w8, #0x5887
00016870  movk     w8, #1, lsl #16
00016874  cmp      w9, w8
00016878  b.gt     #0x16890
0001687c  mov      w8, #0xac44
00016880  cmp      w9, w8
00016884  b.eq     #0x16780
00016888  mov      w8, #0xbb80
0001688c  b        #0x168a8
00016890  mov      w8, #0x5888
00016894  movk     w8, #1, lsl #16
00016898  cmp      w9, w8
0001689c  b.eq     #0x16780
000168a0  mov      w8, #0x7700
000168a4  movk     w8, #1, lsl #16
000168a8  cmp      w9, w8
000168ac  b.eq     #0x16780
000168b0  ldr      w0, [sp, #8]
000168b4  bl       #0x1ddf0
000168b8  mov      w8, #3
000168bc  cmp      w0, #0
000168c0  mov      w9, #8
000168c4  csel     w0, w9, w8, eq
000168c8  b        #0x16780
000168cc  bl       #0x1e020
000168d0  adrp     x8, #0x1f000
000168d4  ldr      x8, [x8, #0x3d0]
000168d8  ldr      w0, [x8, #0xa4]
000168dc  ret      
000168e0  adrp     x8, #0x1f000
000168e4  ldr      x8, [x8, #0x3d0]
000168e8  str      w0, [x8, #0xa4]
000168ec  ret      
000168f0  adrp     x8, #0x1f000
000168f4  ldr      x8, [x8, #0x3d0]
000168f8  ldr      w0, [x8, #0xa8]
000168fc  ret      
00016900  adrp     x8, #0x1f000
00016904  ldr      x8, [x8, #0x3d0]
00016908  str      w0, [x8, #0xa8]
0001690c  ret      
00016910  sub      sp, sp, #0xb0
00016914  stp      x29, x30, [sp, #0x90]
00016918  add      x29, sp, #0x90
0001691c  str      x19, [sp, #0xa0]
00016920  mrs      x19, tpidr_el0
00016924  adrp     x0, #0x6000
00016928  movi     v0.2d, #0000000000000000
0001692c  adrp     x2, #0x6000
00016930  ldr      x8, [x19, #0x28]
00016934  add      x0, x0, #0x19
00016938  add      x2, x2, #0xc4d
0001693c  mov      x1, sp
00016940  stur     x8, [x29, #-8]
00016944  stp      q0, q0, [sp, #0x60]
00016948  stp      q0, q0, [sp, #0x40]
0001694c  stp      q0, q0, [sp, #0x20]
00016950  stp      q0, q0, [sp]
00016954  bl       #0x1dc90
00016958  mov      x0, sp
0001695c  bl       #0x1dca0
00016960  cmp      w0, #2
00016964  b.ne     #0x1699c
00016968  adrp     x0, #0x7000
0001696c  adrp     x2, #0x6000
00016970  add      x0, x0, #0xafb
00016974  add      x2, x2, #0xc4d
00016978  mov      x1, sp
0001697c  bl       #0x1dc90
00016980  ldr      w8, [sp]
00016984  mov      w9, #0x3244
00016988  movk     w9, #0x50, lsl #16
0001698c  cmp      w8, w9
00016990  b.eq     #0x169a4
00016994  mov      w0, #1
00016998  b        #0x169c8
0001699c  mov      w0, #-1
000169a0  b        #0x169c8
000169a4  adrp     x1, #0x6000
000169a8  adrp     x2, #0x6000
000169ac  adrp     x3, #0x6000
000169b0  add      x1, x1, #0xf96
000169b4  add      x2, x2, #0x593
000169b8  add      x3, x3, #0x7b6
000169bc  mov      w0, #6
000169c0  bl       #0x1dac0
000169c4  mov      w0, wzr
000169c8  ldr      x8, [x19, #0x28]
000169cc  ldur     x9, [x29, #-8]
000169d0  cmp      x8, x9
000169d4  b.ne     #0x169e8
000169d8  ldp      x29, x30, [sp, #0x90]
000169dc  ldr      x19, [sp, #0xa0]
000169e0  add      sp, sp, #0xb0
000169e4  ret      
000169e8  bl       #0x1e020
000169ec  sub      sp, sp, #0xb0
000169f0  stp      x29, x30, [sp, #0x90]
000169f4  add      x29, sp, #0x90
000169f8  str      x19, [sp, #0xa0]
000169fc  mrs      x19, tpidr_el0
00016a00  adrp     x0, #0x7000
00016a04  movi     v0.2d, #0000000000000000
00016a08  adrp     x2, #0x6000
00016a0c  ldr      x8, [x19, #0x28]
00016a10  add      x0, x0, #0x899
00016a14  add      x2, x2, #0x4b1
00016a18  mov      x1, sp
00016a1c  stur     x8, [x29, #-8]
00016a20  stp      q0, q0, [sp, #0x60]
00016a24  stp      q0, q0, [sp, #0x40]
00016a28  stp      q0, q0, [sp, #0x20]
00016a2c  stp      q0, q0, [sp]
00016a30  bl       #0x1dc90
00016a34  ldr      x8, [x19, #0x28]
00016a38  ldur     x9, [x29, #-8]
00016a3c  cmp      x8, x9
00016a40  b.ne     #0x16a58
00016a44  ldp      x29, x30, [sp, #0x90]
00016a48  mov      w0, wzr
00016a4c  ldr      x19, [sp, #0xa0]
00016a50  add      sp, sp, #0xb0
00016a54  ret      
00016a58  bl       #0x1e020
00016a5c  sub      sp, sp, #0xb0
00016a60  stp      x29, x30, [sp, #0x90]
00016a64  add      x29, sp, #0x90
00016a68  stp      x20, x19, [sp, #0xa0]
00016a6c  mrs      x20, tpidr_el0
00016a70  adrp     x0, #0x6000
00016a74  movi     v0.2d, #0000000000000000
00016a78  adrp     x2, #0x6000
00016a7c  ldr      x8, [x20, #0x28]
00016a80  add      x0, x0, #0x5cf
00016a84  add      x2, x2, #0xc4d
00016a88  mov      x1, sp
00016a8c  stur     x8, [x29, #-8]
00016a90  stp      q0, q0, [sp, #0x60]
00016a94  stp      q0, q0, [sp, #0x40]
00016a98  stp      q0, q0, [sp, #0x20]
00016a9c  stp      q0, q0, [sp]
00016aa0  bl       #0x1dc90
00016aa4  mov      x0, sp
00016aa8  bl       #0x1dca0
00016aac  mov      w19, w0
00016ab0  adrp     x0, #0x7000
00016ab4  adrp     x2, #0x6000
00016ab8  add      x0, x0, #0x899
00016abc  add      x2, x2, #0x4b1
00016ac0  mov      x1, sp
00016ac4  bl       #0x1dc90
00016ac8  ldr      w8, [sp]
00016acc  mov      w10, #0x7274
00016ad0  ldrb     w9, [sp, #4]
00016ad4  movk     w10, #0x6575, lsl #16
00016ad8  eor      w8, w8, w10
00016adc  ldr      x10, [x20, #0x28]
00016ae0  orr      w8, w8, w9
00016ae4  ldur     x11, [x29, #-8]
00016ae8  cmp      w8, #0
00016aec  cset     w8, ne
00016af0  cmp      w19, #0
00016af4  cset     w9, ne
00016af8  cmp      x10, x11
00016afc  b.ne     #0x16b14
00016b00  ldp      x20, x19, [sp, #0xa0]
00016b04  and      w0, w8, w9
00016b08  ldp      x29, x30, [sp, #0x90]
00016b0c  add      sp, sp, #0xb0
00016b10  ret      
00016b14  bl       #0x1e020
00016b18  sub      sp, sp, #0x140
00016b1c  stp      x29, x30, [sp, #0x110]
00016b20  add      x29, sp, #0x110
00016b24  stp      x28, x21, [sp, #0x120]
00016b28  stp      x20, x19, [sp, #0x130]
00016b2c  mrs      x20, tpidr_el0
00016b30  adrp     x0, #0x6000
00016b34  movi     v0.2d, #0000000000000000
00016b38  adrp     x2, #0x6000
00016b3c  ldr      x8, [x20, #0x28]
00016b40  add      x0, x0, #0x5cf
00016b44  add      x2, x2, #0xc4d
00016b48  add      x1, sp, #0x80
00016b4c  stur     x8, [x29, #-8]
00016b50  stp      q0, q0, [sp, #0xe0]
00016b54  stp      q0, q0, [sp, #0xc0]
00016b58  stp      q0, q0, [sp, #0xa0]
00016b5c  stp      q0, q0, [sp, #0x80]
00016b60  stp      q0, q0, [sp, #0x60]
00016b64  stp      q0, q0, [sp, #0x40]
00016b68  stp      q0, q0, [sp, #0x20]
00016b6c  stp      q0, q0, [sp]
00016b70  bl       #0x1dc90
00016b74  add      x0, sp, #0x80
00016b78  bl       #0x1dca0
00016b7c  mov      w19, w0
00016b80  adrp     x0, #0x6000
00016b84  adrp     x2, #0x7000
00016b88  add      x0, x0, #0x6ca
00016b8c  add      x2, x2, #0xb8a
00016b90  mov      x1, sp
00016b94  bl       #0x1dc90
00016b98  mov      x10, #0x6175
00016b9c  ldr      x8, [sp]
00016ba0  movk     x10, #0x3263, lsl #16
00016ba4  ldrb     w9, [sp, #8]
00016ba8  movk     x10, #0x612c, lsl #32
00016bac  movk     x10, #0x6264, lsl #48
00016bb0  eor      x8, x8, x10
00016bb4  orr      x8, x8, x9
00016bb8  cbz      x8, #0x16bd8
00016bbc  ldr      w8, [sp]
00016bc0  mov      w10, #0x6175
00016bc4  ldrb     w9, [sp, #4]
00016bc8  movk     w10, #0x3263, lsl #16
00016bcc  eor      w8, w8, w10
00016bd0  orr      w8, w8, w9
00016bd4  cbnz     w8, #0x16bfc
00016bd8  adrp     x1, #0x6000
00016bdc  adrp     x2, #0x6000
00016be0  adrp     x3, #0x6000
00016be4  add      x1, x1, #0xf96
00016be8  add      x2, x2, #0xccb
00016bec  add      x3, x3, #0x3d9
00016bf0  mov      w0, #6
00016bf4  bl       #0x1dac0
00016bf8  mov      w19, wzr
00016bfc  adrp     x0, #0x6000
00016c00  adrp     x2, #0x6000
00016c04  add      x0, x0, #0x39
00016c08  add      x2, x2, #0x4b1
00016c0c  mov      x1, sp
00016c10  mov      w21, #0x7274
00016c14  movk     w21, #0x6575, lsl #16
00016c18  bl       #0x1dc90
00016c1c  ldr      w8, [sp]
00016c20  ldrb     w9, [sp, #4]
00016c24  eor      w8, w8, w21
00016c28  orr      w8, w8, w9
00016c2c  cbnz     w8, #0x16c54
00016c30  adrp     x1, #0x6000
00016c34  adrp     x2, #0x7000
00016c38  adrp     x3, #0x6000
00016c3c  add      x1, x1, #0xf96
00016c40  add      x2, x2, #0x456
00016c44  add      x3, x3, #0x3d9
00016c48  mov      w0, #6
00016c4c  bl       #0x1dac0
00016c50  mov      w19, wzr
00016c54  adrp     x0, #0x7000
00016c58  adrp     x2, #0x6000
00016c5c  add      x0, x0, #0x899
00016c60  add      x2, x2, #0x4b1
00016c64  mov      x1, sp
00016c68  bl       #0x1dc90
00016c6c  ldr      w8, [sp]
00016c70  ldrb     w9, [sp, #4]
00016c74  eor      w8, w8, w21
00016c78  orr      w8, w8, w9
00016c7c  cbnz     w8, #0x16ca4
00016c80  adrp     x1, #0x6000
00016c84  adrp     x2, #0x6000
00016c88  adrp     x3, #0x6000
00016c8c  add      x1, x1, #0xf96
00016c90  add      x2, x2, #0x7cf
00016c94  add      x3, x3, #0x3d9
00016c98  mov      w0, #6
00016c9c  bl       #0x1dac0
00016ca0  mov      w19, wzr
00016ca4  adrp     x0, #0x6000
00016ca8  adrp     x2, #0x6000
00016cac  add      x0, x0, #0x19
00016cb0  add      x2, x2, #0xc4d
00016cb4  mov      x1, sp
00016cb8  bl       #0x1dc90
00016cbc  mov      x0, sp
00016cc0  bl       #0x1dca0
00016cc4  cmp      w0, #2
00016cc8  b.ne     #0x16d1c
00016ccc  adrp     x0, #0x7000
00016cd0  adrp     x2, #0x6000
00016cd4  add      x0, x0, #0xafb
00016cd8  add      x2, x2, #0xc4d
00016cdc  mov      x1, sp
00016ce0  bl       #0x1dc90
00016ce4  ldr      w8, [sp]
00016ce8  mov      w9, #0x3244
00016cec  movk     w9, #0x50, lsl #16
00016cf0  cmp      w8, w9
00016cf4  b.ne     #0x16d1c
00016cf8  adrp     x1, #0x6000
00016cfc  adrp     x2, #0x6000
00016d00  adrp     x3, #0x6000
00016d04  add      x1, x1, #0xf96
00016d08  add      x2, x2, #0x593
00016d0c  add      x3, x3, #0x3d9
00016d10  mov      w0, #6
00016d14  bl       #0x1dac0
00016d18  mov      w19, wzr
00016d1c  ldr      x8, [x20, #0x28]
00016d20  ldur     x9, [x29, #-8]
00016d24  cmp      x8, x9
00016d28  b.ne     #0x16d44
00016d2c  mov      w0, w19
00016d30  ldp      x20, x19, [sp, #0x130]
00016d34  ldp      x28, x21, [sp, #0x120]
00016d38  ldp      x29, x30, [sp, #0x110]
00016d3c  add      sp, sp, #0x140
00016d40  ret      
00016d44  bl       #0x1e020
00016d48  sub      sp, sp, #0xc0
00016d4c  stp      x29, x30, [sp, #0x90]
00016d50  add      x29, sp, #0x90
00016d54  str      x21, [sp, #0xa0]
00016d58  stp      x20, x19, [sp, #0xb0]
00016d5c  mrs      x20, tpidr_el0
00016d60  adrp     x0, #0x7000
00016d64  movi     v0.2d, #0000000000000000
00016d68  adrp     x2, #0x6000
00016d6c  ldr      x8, [x20, #0x28]
00016d70  add      x0, x0, #0xb8e
00016d74  add      x2, x2, #0xc4d
00016d78  mov      x1, sp
00016d7c  stur     x8, [x29, #-8]
00016d80  stp      q0, q0, [sp, #0x60]
00016d84  stp      q0, q0, [sp, #0x40]
00016d88  stp      q0, q0, [sp, #0x20]
00016d8c  stp      q0, q0, [sp]
00016d90  bl       #0x1dc90
00016d94  mov      x10, #0x6175
00016d98  ldr      x8, [sp]
00016d9c  movk     x10, #0x3263, lsl #16
00016da0  ldrb     w9, [sp, #8]
00016da4  movk     x10, #0x612c, lsl #32
00016da8  movk     x10, #0x6264, lsl #48
00016dac  eor      x8, x8, x10
00016db0  orr      x8, x8, x9
00016db4  cbz      x8, #0x16de4
00016db8  mov      x0, sp
00016dbc  bl       #0x1dca0
00016dc0  ldr      w8, [sp]
00016dc4  mov      w10, #0x6175
00016dc8  ldrb     w9, [sp, #4]
00016dcc  movk     w10, #0x3263, lsl #16
00016dd0  eor      w8, w8, w10
00016dd4  orr      w8, w8, w9
00016dd8  cbz      w8, #0x16de4
00016ddc  mov      w19, w0
00016de0  b        #0x16e08
00016de4  adrp     x1, #0x6000
00016de8  adrp     x2, #0x7000
00016dec  adrp     x3, #0x6000
00016df0  add      x1, x1, #0xf96
00016df4  add      x2, x2, #0xba4
00016df8  add      x3, x3, #0x986
00016dfc  mov      w0, #6
00016e00  bl       #0x1dac0
00016e04  mov      w19, wzr
00016e08  adrp     x0, #0x6000
00016e0c  adrp     x2, #0x6000
00016e10  add      x0, x0, #0x39
00016e14  add      x2, x2, #0x4b1
00016e18  mov      x1, sp
00016e1c  mov      w21, #0x7274
00016e20  movk     w21, #0x6575, lsl #16
00016e24  bl       #0x1dc90
00016e28  ldr      w8, [sp]
00016e2c  ldrb     w9, [sp, #4]
00016e30  eor      w8, w8, w21
00016e34  orr      w8, w8, w9
00016e38  cbnz     w8, #0x16e60
00016e3c  adrp     x1, #0x6000
00016e40  adrp     x2, #0x6000
00016e44  adrp     x3, #0x6000
00016e48  add      x1, x1, #0xf96
00016e4c  add      x2, x2, #0xb19
00016e50  add      x3, x3, #0x986
00016e54  mov      w0, #6
00016e58  bl       #0x1dac0
00016e5c  mov      w19, wzr
00016e60  adrp     x0, #0x7000
00016e64  adrp     x2, #0x6000
00016e68  add      x0, x0, #0x899
00016e6c  add      x2, x2, #0x4b1
00016e70  mov      x1, sp
00016e74  bl       #0x1dc90
00016e78  ldr      w8, [sp]
00016e7c  ldrb     w9, [sp, #4]
00016e80  eor      w8, w8, w21
00016e84  orr      w8, w8, w9
00016e88  cbnz     w8, #0x16eb0
00016e8c  adrp     x1, #0x6000
00016e90  adrp     x2, #0x6000
00016e94  adrp     x3, #0x6000
00016e98  add      x1, x1, #0xf96
00016e9c  add      x2, x2, #0x28f
00016ea0  add      x3, x3, #0x986
00016ea4  mov      w0, #6
00016ea8  bl       #0x1dac0
00016eac  mov      w19, wzr
00016eb0  ldr      x8, [x20, #0x28]
00016eb4  ldur     x9, [x29, #-8]
00016eb8  cmp      x8, x9
00016ebc  b.ne     #0x16ed8
00016ec0  mov      w0, w19
00016ec4  ldr      x21, [sp, #0xa0]
00016ec8  ldp      x20, x19, [sp, #0xb0]
00016ecc  ldp      x29, x30, [sp, #0x90]
00016ed0  add      sp, sp, #0xc0
00016ed4  ret      
00016ed8  bl       #0x1e020
00016edc  sub      sp, sp, #0x140
00016ee0  stp      x29, x30, [sp, #0x110]
00016ee4  add      x29, sp, #0x110
00016ee8  str      x28, [sp, #0x120]
00016eec  stp      x20, x19, [sp, #0x130]
00016ef0  mrs      x19, tpidr_el0
00016ef4  mov      x10, #0x6175
00016ef8  movi     v0.2d, #0000000000000000
00016efc  ldr      x8, [x19, #0x28]
00016f00  movk     x10, #0x3263, lsl #16
00016f04  movk     x10, #0x612c, lsl #32
00016f08  stur     x8, [x29, #-8]
00016f0c  movk     x10, #0x6264, lsl #48
00016f10  stp      q0, q0, [sp]
00016f14  ldr      x8, [sp]
00016f18  stp      q0, q0, [sp, #0x60]
00016f1c  ldrb     w9, [sp, #8]
00016f20  stp      q0, q0, [sp, #0x40]
00016f24  stp      q0, q0, [sp, #0x20]
00016f28  eor      x8, x8, x10
00016f2c  orr      x8, x8, x9
00016f30  cbz      x8, #0x16f50
00016f34  ldr      w8, [sp]
00016f38  mov      w10, #0x6175
00016f3c  ldrb     w9, [sp, #4]
00016f40  movk     w10, #0x3263, lsl #16
00016f44  eor      w8, w8, w10
00016f48  orr      w8, w8, w9
00016f4c  cbnz     w8, #0x16f70
00016f50  adrp     x1, #0x6000
00016f54  adrp     x2, #0x7000
00016f58  adrp     x3, #0x7000
00016f5c  add      x1, x1, #0xf96
00016f60  add      x2, x2, #0xba4
00016f64  add      x3, x3, #0x2b1
00016f68  mov      w0, #6
00016f6c  bl       #0x1dac0
00016f70  adrp     x0, #0x6000
00016f74  adrp     x2, #0x6000
00016f78  add      x0, x0, #0x39
00016f7c  add      x2, x2, #0x4b1
00016f80  mov      x1, sp
00016f84  mov      w20, #0x7274
00016f88  movk     w20, #0x6575, lsl #16
00016f8c  bl       #0x1dc90
00016f90  ldr      w8, [sp]
00016f94  ldrb     w9, [sp, #4]
00016f98  eor      w8, w8, w20
00016f9c  orr      w8, w8, w9
00016fa0  cbnz     w8, #0x16fc4
00016fa4  adrp     x1, #0x6000
00016fa8  adrp     x2, #0x6000
00016fac  adrp     x3, #0x7000
00016fb0  add      x1, x1, #0xf96
00016fb4  add      x2, x2, #0xb19
00016fb8  add      x3, x3, #0x2b1
00016fbc  mov      w0, #6
00016fc0  bl       #0x1dac0
00016fc4  adrp     x0, #0x7000
00016fc8  adrp     x2, #0x6000
00016fcc  add      x0, x0, #0x899
00016fd0  add      x2, x2, #0x4b1
00016fd4  mov      x1, sp
00016fd8  bl       #0x1dc90
00016fdc  ldr      w8, [sp]
00016fe0  ldrb     w9, [sp, #4]
00016fe4  eor      w8, w8, w20
00016fe8  orr      w8, w8, w9
00016fec  cbnz     w8, #0x17010
00016ff0  adrp     x1, #0x6000
00016ff4  adrp     x2, #0x6000
00016ff8  adrp     x3, #0x7000
00016ffc  add      x1, x1, #0xf96
00017000  add      x2, x2, #0x28f
00017004  add      x3, x3, #0x2b1
00017008  mov      w0, #6
0001700c  bl       #0x1dac0
00017010  movi     v0.2d, #0000000000000000
00017014  adrp     x0, #0x6000
00017018  adrp     x2, #0x6000
0001701c  add      x0, x0, #0x19
00017020  add      x2, x2, #0xc4d
00017024  add      x1, sp, #0x80
00017028  stp      q0, q0, [sp, #0xe0]
0001702c  stp      q0, q0, [sp, #0xc0]
00017030  stp      q0, q0, [sp, #0xa0]
00017034  stp      q0, q0, [sp, #0x80]
00017038  bl       #0x1dc90
0001703c  add      x0, sp, #0x80
00017040  bl       #0x1dca0
00017044  cmp      w0, #2
00017048  b.ne     #0x17078
0001704c  adrp     x0, #0x7000
00017050  adrp     x2, #0x6000
00017054  add      x0, x0, #0xafb
00017058  add      x2, x2, #0xc4d
0001705c  add      x1, sp, #0x80
00017060  bl       #0x1dc90
00017064  ldr      w8, [sp, #0x80]
00017068  mov      w9, #0x3244
0001706c  movk     w9, #0x50, lsl #16
00017070  cmp      w8, w9
00017074  b.eq     #0x170a0
00017078  mov      w0, wzr
0001707c  ldr      x8, [x19, #0x28]
00017080  ldur     x9, [x29, #-8]
00017084  cmp      x8, x9
00017088  b.ne     #0x170c8
0001708c  ldp      x20, x19, [sp, #0x130]
00017090  ldp      x29, x30, [sp, #0x110]
00017094  ldr      x28, [sp, #0x120]
00017098  add      sp, sp, #0x140
0001709c  ret      
000170a0  adrp     x1, #0x6000
000170a4  adrp     x2, #0x6000
000170a8  adrp     x3, #0x6000
000170ac  add      x1, x1, #0xf96
000170b0  add      x2, x2, #0x593
000170b4  add      x3, x3, #0x7b6
000170b8  mov      w0, #6
000170bc  bl       #0x1dac0
000170c0  mov      w0, #1
000170c4  b        #0x1707c
000170c8  bl       #0x1e020
000170cc  sub      sp, sp, #0xb0
000170d0  stp      x29, x30, [sp, #0x90]
000170d4  add      x29, sp, #0x90
000170d8  str      x19, [sp, #0xa0]
000170dc  mrs      x19, tpidr_el0
000170e0  adrp     x0, #0x6000
000170e4  movi     v0.2d, #0000000000000000
000170e8  adrp     x2, #0x7000
000170ec  ldr      x8, [x19, #0x28]
000170f0  add      x0, x0, #0x6ca
000170f4  add      x2, x2, #0xb8a
000170f8  mov      x1, sp
000170fc  stur     x8, [x29, #-8]
00017100  stp      q0, q0, [sp, #0x60]
00017104  stp      q0, q0, [sp, #0x40]
00017108  stp      q0, q0, [sp, #0x20]
0001710c  stp      q0, q0, [sp]
00017110  bl       #0x1dc90
00017114  mov      x10, #0x6175
00017118  ldr      x8, [sp]
0001711c  movk     x10, #0x3263, lsl #16
00017120  ldrb     w9, [sp, #8]
00017124  movk     x10, #0x612c, lsl #32
00017128  movk     x10, #0x6264, lsl #48
0001712c  eor      x8, x8, x10
00017130  orr      x8, x8, x9
00017134  cbz      x8, #0x1715c
00017138  ldr      w8, [sp]
0001713c  mov      w10, #0x6175
00017140  ldrb     w9, [sp, #4]
00017144  movk     w10, #0x3263, lsl #16
00017148  eor      w8, w8, w10
0001714c  orr      w8, w8, w9
00017150  cbz      w8, #0x1715c
00017154  mov      w0, wzr
00017158  b        #0x17180
0001715c  adrp     x1, #0x6000
00017160  adrp     x2, #0x6000
00017164  adrp     x3, #0x7000
00017168  add      x1, x1, #0xf96
0001716c  add      x2, x2, #0x805
00017170  add      x3, x3, #0xcf5
00017174  mov      w0, #6
00017178  bl       #0x1dac0
0001717c  mov      w0, #1
00017180  ldr      x8, [x19, #0x28]
00017184  ldur     x9, [x29, #-8]
00017188  cmp      x8, x9
0001718c  b.ne     #0x171a0
00017190  ldp      x29, x30, [sp, #0x90]
00017194  ldr      x19, [sp, #0xa0]
00017198  add      sp, sp, #0xb0
0001719c  ret      
000171a0  bl       #0x1e020
000171a4  sub      sp, sp, #0xb0
000171a8  stp      x29, x30, [sp, #0x90]
000171ac  add      x29, sp, #0x90
000171b0  str      x19, [sp, #0xa0]
000171b4  mrs      x19, tpidr_el0
000171b8  adrp     x0, #0x6000
000171bc  movi     v0.2d, #0000000000000000
000171c0  adrp     x2, #0x7000
000171c4  ldr      x8, [x19, #0x28]
000171c8  add      x0, x0, #0x108
000171cc  add      x2, x2, #0
000171d0  mov      x1, sp
000171d4  stur     x8, [x29, #-8]
000171d8  stp      q0, q0, [sp, #0x60]
000171dc  stp      q0, q0, [sp, #0x40]
000171e0  stp      q0, q0, [sp, #0x20]
000171e4  stp      q0, q0, [sp]
000171e8  bl       #0x1dc90
000171ec  mov      x0, sp
000171f0  bl       #0x1dca0
000171f4  ldr      x8, [x19, #0x28]
000171f8  ldur     x9, [x29, #-8]
000171fc  cmp      x8, x9
00017200  b.ne     #0x17214
00017204  ldp      x29, x30, [sp, #0x90]
00017208  ldr      x19, [sp, #0xa0]
0001720c  add      sp, sp, #0xb0
00017210  ret      
00017214  bl       #0x1e020
00017218  sub      sp, sp, #0xb0
0001721c  stp      x29, x30, [sp, #0x90]
00017220  add      x29, sp, #0x90
00017224  str      x19, [sp, #0xa0]
00017228  mrs      x19, tpidr_el0
0001722c  adrp     x0, #0x6000
00017230  movi     v0.2d, #0000000000000000
00017234  adrp     x2, #0x6000
00017238  ldr      x8, [x19, #0x28]
0001723c  add      x0, x0, #0x5e6
00017240  add      x2, x2, #0xc4d
00017244  mov      x1, sp
00017248  stur     x8, [x29, #-8]
0001724c  stp      q0, q0, [sp, #0x60]
00017250  stp      q0, q0, [sp, #0x40]
00017254  stp      q0, q0, [sp, #0x20]
00017258  stp      q0, q0, [sp]
0001725c  bl       #0x1dc90
00017260  mov      x0, sp
00017264  bl       #0x1dca0
00017268  ldr      x8, [x19, #0x28]
0001726c  ldur     x9, [x29, #-8]
00017270  cmp      x8, x9
00017274  b.ne     #0x17288
00017278  ldp      x29, x30, [sp, #0x90]
0001727c  ldr      x19, [sp, #0xa0]
00017280  add      sp, sp, #0xb0
00017284  ret      
00017288  bl       #0x1e020
0001728c  sub      sp, sp, #0xb0
00017290  stp      x29, x30, [sp, #0x90]
00017294  add      x29, sp, #0x90
00017298  str      x19, [sp, #0xa0]
0001729c  mrs      x19, tpidr_el0
000172a0  adrp     x0, #0x7000
000172a4  movi     v0.2d, #0000000000000000
000172a8  adrp     x2, #0x7000
000172ac  ldr      x8, [x19, #0x28]
000172b0  add      x0, x0, #0x8b4
000172b4  add      x2, x2, #0x48c
000172b8  mov      x1, sp
000172bc  stur     x8, [x29, #-8]
000172c0  stp      q0, q0, [sp, #0x60]
000172c4  stp      q0, q0, [sp, #0x40]
000172c8  stp      q0, q0, [sp, #0x20]
000172cc  stp      q0, q0, [sp]
000172d0  bl       #0x1dc90
000172d4  mov      x0, sp
000172d8  bl       #0x1dca0
000172dc  ldr      x8, [x19, #0x28]
000172e0  cmp      w0, #0
000172e4  ldur     x9, [x29, #-8]
000172e8  cset     w0, ne
000172ec  cmp      x8, x9
000172f0  b.ne     #0x17304
000172f4  ldp      x29, x30, [sp, #0x90]
000172f8  ldr      x19, [sp, #0xa0]
000172fc  add      sp, sp, #0xb0
00017300  ret      
00017304  bl       #0x1e020
00017308  sub      sp, sp, #0xb0
0001730c  stp      x29, x30, [sp, #0x90]
00017310  add      x29, sp, #0x90
00017314  str      x19, [sp, #0xa0]
00017318  mrs      x19, tpidr_el0
0001731c  adrp     x0, #0x6000
00017320  movi     v0.2d, #0000000000000000
00017324  adrp     x2, #0x6000
00017328  ldr      x8, [x19, #0x28]
0001732c  add      x0, x0, #0x19
00017330  add      x2, x2, #0xc4d
00017334  mov      x1, sp
00017338  stur     x8, [x29, #-8]
0001733c  stp      q0, q0, [sp, #0x60]
00017340  stp      q0, q0, [sp, #0x40]
00017344  stp      q0, q0, [sp, #0x20]
00017348  stp      q0, q0, [sp]
0001734c  bl       #0x1dc90
00017350  mov      x0, sp
00017354  bl       #0x1dca0
00017358  ldr      x8, [x19, #0x28]
0001735c  ldur     x9, [x29, #-8]
00017360  cmp      x8, x9
00017364  b.ne     #0x17378
00017368  ldp      x29, x30, [sp, #0x90]
0001736c  ldr      x19, [sp, #0xa0]
00017370  add      sp, sp, #0xb0
00017374  ret      
00017378  bl       #0x1e020
0001737c  sub      sp, sp, #0xb0
00017380  stp      x29, x30, [sp, #0x90]
00017384  add      x29, sp, #0x90
00017388  stp      x20, x19, [sp, #0xa0]
0001738c  mrs      x20, tpidr_el0
00017390  adrp     x0, #0x7000
00017394  movi     v0.2d, #0000000000000000
00017398  adrp     x2, #0x6000
0001739c  ldr      x8, [x20, #0x28]
000173a0  add      x0, x0, #0x516
000173a4  add      x2, x2, #0xc4d
000173a8  mov      x1, sp
000173ac  stur     x8, [x29, #-8]
000173b0  stp      q0, q0, [sp, #0x60]
000173b4  stp      q0, q0, [sp, #0x40]
000173b8  stp      q0, q0, [sp, #0x20]
000173bc  stp      q0, q0, [sp]
000173c0  bl       #0x1dc90
000173c4  mov      x0, sp
000173c8  bl       #0x1dca0
000173cc  mov      w19, w0
000173d0  adrp     x1, #0x6000
000173d4  adrp     x2, #0x7000
000173d8  adrp     x3, #0x6000
000173dc  add      x1, x1, #0xf96
000173e0  add      x2, x2, #0x2c4
000173e4  add      x3, x3, #0x994
000173e8  mov      w0, #6
000173ec  mov      w4, w19
000173f0  bl       #0x1dac0
000173f4  ldr      x8, [x20, #0x28]
000173f8  ldur     x9, [x29, #-8]
000173fc  cmp      x8, x9
00017400  b.ne     #0x17418
00017404  mov      w0, w19
00017408  ldp      x20, x19, [sp, #0xa0]
0001740c  ldp      x29, x30, [sp, #0x90]
00017410  add      sp, sp, #0xb0
00017414  ret      
00017418  bl       #0x1e020
0001741c  sub      sp, sp, #0xb0
00017420  stp      x29, x30, [sp, #0x90]
00017424  add      x29, sp, #0x90
00017428  str      x19, [sp, #0xa0]
0001742c  mrs      x19, tpidr_el0
00017430  adrp     x0, #0x6000
00017434  movi     v0.2d, #0000000000000000
00017438  adrp     x2, #0x7000
0001743c  ldr      x8, [x19, #0x28]
00017440  add      x0, x0, #0x6ca
00017444  add      x2, x2, #0xa13
00017448  mov      x1, sp
0001744c  stur     x8, [x29, #-8]
00017450  stp      q0, q0, [sp, #0x60]
00017454  stp      q0, q0, [sp, #0x40]
00017458  stp      q0, q0, [sp, #0x20]
0001745c  stp      q0, q0, [sp]
00017460  bl       #0x1dc90
00017464  mov      x10, #0x6175
00017468  ldr      x8, [sp]
0001746c  movk     x10, #0x3263, lsl #16
00017470  ldrb     w9, [sp, #8]
00017474  movk     x10, #0x612c, lsl #32
00017478  movk     x10, #0x6264, lsl #48
0001747c  eor      x8, x8, x10
00017480  orr      x8, x8, x9
00017484  cbz      x8, #0x174ac
00017488  ldr      w8, [sp]
0001748c  mov      w10, #0x6175
00017490  ldrb     w9, [sp, #4]
00017494  movk     w10, #0x3263, lsl #16
00017498  eor      w8, w8, w10
0001749c  orr      w8, w8, w9
000174a0  cmp      w8, #0
000174a4  cset     w0, eq
000174a8  b        #0x174b0
000174ac  mov      w0, #1
000174b0  ldr      x8, [x19, #0x28]
000174b4  ldur     x9, [x29, #-8]
000174b8  cmp      x8, x9
000174bc  b.ne     #0x174d0
000174c0  ldp      x29, x30, [sp, #0x90]
000174c4  ldr      x19, [sp, #0xa0]
000174c8  add      sp, sp, #0xb0
000174cc  ret      
000174d0  bl       #0x1e020
000174d4  sub      sp, sp, #0xb0
000174d8  stp      x29, x30, [sp, #0x90]
000174dc  add      x29, sp, #0x90
000174e0  str      x19, [sp, #0xa0]
000174e4  mrs      x19, tpidr_el0
000174e8  adrp     x0, #0x7000
000174ec  movi     v0.2d, #0000000000000000
000174f0  adrp     x2, #0x7000
000174f4  ldr      x8, [x19, #0x28]
000174f8  add      x0, x0, #0x8ce
000174fc  add      x2, x2, #0x1c1
00017500  mov      x1, sp
00017504  stur     x8, [x29, #-8]
00017508  stp      q0, q0, [sp, #0x60]
0001750c  stp      q0, q0, [sp, #0x40]
00017510  stp      q0, q0, [sp, #0x20]
00017514  stp      q0, q0, [sp]
00017518  bl       #0x1dc90
0001751c  mov      x0, sp
00017520  bl       #0x1dca0
00017524  ldr      x8, [x19, #0x28]
00017528  ldur     x9, [x29, #-8]
0001752c  cmp      x8, x9
00017530  b.ne     #0x17544
00017534  ldp      x29, x30, [sp, #0x90]
00017538  ldr      x19, [sp, #0xa0]
0001753c  add      sp, sp, #0xb0
00017540  ret      
00017544  bl       #0x1e020
00017548  mov      w8, w0
0001754c  mov      w0, #0x54
00017550  mov      w9, #0xb10f
00017554  movk     w9, #2, lsl #16
00017558  cmp      w8, w9
0001755c  b.le     #0x17598
00017560  mov      w9, #0x621f
00017564  movk     w9, #5, lsl #16
00017568  cmp      w8, w9
0001756c  b.gt     #0x175cc
00017570  mov      w9, #0xb110
00017574  movk     w9, #2, lsl #16
00017578  cmp      w8, w9
0001757c  b.eq     #0x175f4
00017580  mov      w9, #0xee00
00017584  movk     w9, #2, lsl #16
00017588  cmp      w8, w9
0001758c  b.ne     #0x17608
00017590  mov      w0, #0x11
00017594  ret      
00017598  mov      w9, #0xbb80
0001759c  cmp      w8, w9
000175a0  b.eq     #0x175fc
000175a4  mov      w9, #0x5888
000175a8  movk     w9, #1, lsl #16
000175ac  cmp      w8, w9
000175b0  b.eq     #0x1760c
000175b4  mov      w9, #0x7700
000175b8  movk     w9, #1, lsl #16
000175bc  cmp      w8, w9
000175c0  b.ne     #0x17608
000175c4  mov      w0, #0x25
000175c8  ret      
000175cc  mov      w9, #0x6220
000175d0  movk     w9, #5, lsl #16
000175d4  cmp      w8, w9
000175d8  b.eq     #0x17604
000175dc  mov      w9, #0xdc00
000175e0  movk     w9, #5, lsl #16
000175e4  cmp      w8, w9
000175e8  b.ne     #0x17608
000175ec  mov      w0, #8
000175f0  ret      
000175f4  mov      w0, #0x14
000175f8  ret      
000175fc  mov      w0, #0x4d
00017600  ret      
00017604  mov      w0, #9
00017608  ret      
0001760c  mov      w0, #0x29
00017610  ret      
00017614  stp      x29, x30, [sp, #-0x10]!
00017618  mov      x29, sp
0001761c  cmp      w1, #1
00017620  b.gt     #0x17630
00017624  subs     w0, w0, #3
00017628  b.vc     #0x17670
0001762c  b        #0x17654
00017630  cmp      w1, #4
00017634  b.hi     #0x17644
00017638  subs     w0, w0, #2
0001763c  b.vc     #0x17670
00017640  b        #0x17654
00017644  cmp      w1, #9
00017648  b.hi     #0x17658
0001764c  subs     w0, w0, #1
00017650  b.vc     #0x17670
00017654  bl       #0x1dba0
00017658  cmp      w1, #0x14
0001765c  b.lo     #0x17670
00017660  cmp      w1, #0x18
00017664  b.hi     #0x17678
00017668  adds     w0, w0, #1
0001766c  b.vs     #0x17688
00017670  ldp      x29, x30, [sp], #0x10
00017674  ret      
00017678  cmp      w1, #0x1d
0001767c  b.hi     #0x1768c
00017680  adds     w0, w0, #2
00017684  b.vc     #0x17670
00017688  bl       #0x1daf0
0001768c  cmp      w1, #0x22
00017690  b.hi     #0x176a0
00017694  adds     w0, w0, #3
00017698  b.vc     #0x17670
0001769c  b        #0x17688
000176a0  cmp      w1, #0x27
000176a4  b.hi     #0x176b4
000176a8  adds     w0, w0, #4
000176ac  b.vc     #0x17670
000176b0  b        #0x17688
000176b4  cmp      w1, #0x2c
000176b8  b.hi     #0x176c8
000176bc  adds     w0, w0, #5
000176c0  b.vc     #0x17670
000176c4  b        #0x17688
000176c8  cmp      w1, #0x31
000176cc  b.hi     #0x176dc
000176d0  adds     w0, w0, #6
000176d4  b.vc     #0x17670
000176d8  b        #0x17688
000176dc  adds     w0, w0, #7
000176e0  b.vc     #0x17670
000176e4  b        #0x17688
000176e8  stp      x29, x30, [sp, #-0x10]!
000176ec  mov      x29, sp
000176f0  cmp      w1, #1
000176f4  b.gt     #0x17704
000176f8  subs     w0, w0, #2
000176fc  b.vc     #0x1772c
00017700  b        #0x17714
00017704  cmp      w1, #2
00017708  b.ne     #0x17718
0001770c  subs     w0, w0, #1
00017710  b.vc     #0x1772c
00017714  bl       #0x1dba0
00017718  cmp      w1, #4
0001771c  b.lo     #0x1772c
00017720  b.ne     #0x17734
00017724  adds     w0, w0, #1
00017728  b.vs     #0x17744
0001772c  ldp      x29, x30, [sp], #0x10
00017730  ret      
00017734  cmp      w1, #5
00017738  b.hi     #0x17748
0001773c  adds     w0, w0, #2
00017740  b.vc     #0x1772c
00017744  bl       #0x1daf0
00017748  cmp      w1, #6
0001774c  b.ne     #0x1775c
00017750  adds     w0, w0, #3
00017754  b.vc     #0x1772c
00017758  b        #0x17744
0001775c  cmp      w1, #7
00017760  b.hi     #0x17770
00017764  adds     w0, w0, #4
00017768  b.vc     #0x1772c
0001776c  b        #0x17744
00017770  cmp      w1, #8
00017774  b.ne     #0x17784
00017778  adds     w0, w0, #5
0001777c  b.vc     #0x1772c
00017780  b        #0x17744
00017784  cmp      w1, #9
00017788  b.hi     #0x17798
0001778c  adds     w0, w0, #6
00017790  b.vc     #0x1772c
00017794  b        #0x17744
00017798  adds     w0, w0, #7
0001779c  cset     w8, vs
000177a0  cmp      w1, #0xa
000177a4  cbz      w8, #0x1772c
000177a8  b        #0x17744
000177ac  mov      w8, w0
000177b0  mov      w0, #0x3c00
000177b4  mov      w9, #0xb10f
000177b8  movk     w9, #2, lsl #16
000177bc  cmp      w8, w9
000177c0  b.le     #0x177fc
000177c4  mov      w9, #0x621f
000177c8  movk     w9, #5, lsl #16
000177cc  cmp      w8, w9
000177d0  b.gt     #0x17830
000177d4  mov      w9, #0xb110
000177d8  movk     w9, #2, lsl #16
000177dc  cmp      w8, w9
000177e0  b.eq     #0x17858
000177e4  mov      w9, #0xee00
000177e8  movk     w9, #2, lsl #16
000177ec  cmp      w8, w9
000177f0  b.ne     #0x1786c
000177f4  mov      w0, #0x1b90
000177f8  ret      
000177fc  mov      w9, #0xbb80
00017800  cmp      w8, w9
00017804  b.eq     #0x17860
00017808  mov      w9, #0x5888
0001780c  movk     w9, #1, lsl #16
00017810  cmp      w8, w9
00017814  b.eq     #0x17870
00017818  mov      w9, #0x7700
0001781c  movk     w9, #1, lsl #16
00017820  cmp      w8, w9
00017824  b.ne     #0x1786c
00017828  mov      w0, #0x2958
0001782c  ret      
00017830  mov      w9, #0x6220
00017834  movk     w9, #5, lsl #16
00017838  cmp      w8, w9
0001783c  b.eq     #0x17868
00017840  mov      w9, #0xdc00
00017844  movk     w9, #5, lsl #16
00017848  cmp      w8, w9
0001784c  b.ne     #0x1786c
00017850  mov      w0, #0xdc8
00017854  ret      
00017858  mov      w0, #0x1e00
0001785c  ret      
00017860  mov      w0, #0x3720
00017864  ret      
00017868  mov      w0, #0xf00
0001786c  ret      
00017870  mov      w0, #0x2d00
00017874  ret      
00017878  sub      sp, sp, #0xb0
0001787c  stp      x29, x30, [sp, #0x90]
00017880  add      x29, sp, #0x90
00017884  str      x19, [sp, #0xa0]
00017888  mrs      x19, tpidr_el0
0001788c  adrp     x0, #0x7000
00017890  movi     v0.2d, #0000000000000000
00017894  adrp     x2, #0x6000
00017898  ldr      x8, [x19, #0x28]
0001789c  add      x0, x0, #0x7e0
000178a0  add      x2, x2, #0xc4d
000178a4  mov      x1, sp
000178a8  stur     x8, [x29, #-8]
000178ac  stp      q0, q0, [sp, #0x60]
000178b0  stp      q0, q0, [sp, #0x40]
000178b4  stp      q0, q0, [sp, #0x20]
000178b8  stp      q0, q0, [sp]
000178bc  bl       #0x1dc90
000178c0  mov      x0, sp
000178c4  bl       #0x1dca0
000178c8  ldr      x8, [x19, #0x28]
000178cc  ldur     x9, [x29, #-8]
000178d0  cmp      x8, x9
000178d4  b.ne     #0x178e8
000178d8  ldp      x29, x30, [sp, #0x90]
000178dc  ldr      x19, [sp, #0xa0]
000178e0  add      sp, sp, #0xb0
000178e4  ret      
000178e8  bl       #0x1e020
000178ec  sub      sp, sp, #0xb0
000178f0  stp      x29, x30, [sp, #0x90]
000178f4  add      x29, sp, #0x90
000178f8  str      x19, [sp, #0xa0]
000178fc  mrs      x19, tpidr_el0
00017900  adrp     x0, #0x6000
00017904  movi     v0.2d, #0000000000000000
00017908  adrp     x2, #0x6000
0001790c  ldr      x8, [x19, #0x28]
00017910  add      x0, x0, #0x36a
00017914  add      x2, x2, #0xc4d
00017918  mov      x1, sp
0001791c  stur     x8, [x29, #-8]
00017920  stp      q0, q0, [sp, #0x60]
00017924  stp      q0, q0, [sp, #0x40]
00017928  stp      q0, q0, [sp, #0x20]
0001792c  stp      q0, q0, [sp]
00017930  bl       #0x1dc90
00017934  mov      x0, sp
00017938  bl       #0x1dca0
0001793c  ldr      x8, [x19, #0x28]
00017940  cmp      w0, #1
00017944  ldur     x9, [x29, #-8]
00017948  cset     w0, eq
0001794c  cmp      x8, x9
00017950  b.ne     #0x17964
00017954  ldp      x29, x30, [sp, #0x90]
00017958  ldr      x19, [sp, #0xa0]
0001795c  add      sp, sp, #0xb0
00017960  ret      
00017964  bl       #0x1e020
00017968  cmp      w1, #1
0001796c  b.lt     #0x17980
00017970  ldrb     w8, [x0]
00017974  cbz      w8, #0x17988
00017978  mov      w0, wzr
0001797c  ret      
00017980  mov      w0, #1
00017984  ret      
00017988  mov      w8, w1
0001798c  mov      w10, #1
00017990  mov      x9, x10
00017994  cmp      x8, x10
00017998  b.eq     #0x179a8
0001799c  ldrb     w11, [x0, x9]
000179a0  add      x10, x9, #1
000179a4  cbz      w11, #0x17990
000179a8  cmp      x9, x8
000179ac  cset     w0, hs
000179b0  ret      
000179b4  sub      sp, sp, #0xb0
000179b8  stp      x29, x30, [sp, #0x90]
000179bc  add      x29, sp, #0x90
000179c0  stp      x20, x19, [sp, #0xa0]
000179c4  mrs      x20, tpidr_el0
000179c8  mov      x19, x0
000179cc  movi     v0.2d, #0000000000000000
000179d0  ldr      x8, [x20, #0x28]
000179d4  mov      x0, sp
000179d8  mov      w4, w1
000179dc  stur     x8, [x29, #-8]
000179e0  stp      q0, q0, [sp, #0x60]
000179e4  stp      q0, q0, [sp, #0x40]
000179e8  stp      q0, q0, [sp, #0x20]
000179ec  stp      q0, q0, [sp]
000179f0  bl       #0x17a24
000179f4  mov      x1, sp
000179f8  mov      x0, x19
000179fc  bl       #0x1de10
00017a00  ldr      x8, [x20, #0x28]
00017a04  ldur     x9, [x29, #-8]
00017a08  cmp      x8, x9
00017a0c  b.ne     #0x17a20
00017a10  ldp      x20, x19, [sp, #0xa0]
00017a14  ldp      x29, x30, [sp, #0x90]
00017a18  add      sp, sp, #0xb0
00017a1c  ret      
00017a20  bl       #0x1e020
00017a24  sub      sp, sp, #0x110
00017a28  stp      x29, x30, [sp, #0xf0]
00017a2c  add      x29, sp, #0xf0
00017a30  stp      x28, x19, [sp, #0x100]
00017a34  stp      q0, q1, [sp]
00017a38  mov      x10, sp
00017a3c  stp      x5, x6, [x29, #-0x68]
00017a40  mov      x11, #-0x20
00017a44  stur     x4, [x29, #-0x70]
00017a48  add      x9, x29, #0x20
00017a4c  stur     x7, [x29, #-0x58]
00017a50  add      x10, x10, #0x80
00017a54  stp      q2, q3, [sp, #0x20]
00017a58  movk     x11, #0xff80, lsl #32
00017a5c  stp      q4, q5, [sp, #0x40]
00017a60  adrp     x2, #0x5000
00017a64  stp      q6, q7, [sp, #0x60]
00017a68  mrs      x19, tpidr_el0
00017a6c  ldr      x8, [x19, #0x28]
00017a70  add      x2, x2, #0xee2
00017a74  movi     v0.2d, #0000000000000000
00017a78  sub      x3, x29, #0x50
00017a7c  mov      w1, #0x80
00017a80  stur     x8, [x29, #-8]
00017a84  sub      x8, x29, #0x70
00017a88  add      x8, x8, #0x20
00017a8c  stp      q0, q0, [x29, #-0x30]
00017a90  stp      x10, x11, [x29, #-0x20]
00017a94  stp      x9, x8, [x29, #-0x30]
00017a98  ldp      q0, q1, [x29, #-0x30]
00017a9c  stp      q0, q1, [x29, #-0x50]
00017aa0  bl       #0x1e030
00017aa4  ldr      x8, [x19, #0x28]
00017aa8  ldur     x9, [x29, #-8]
00017aac  cmp      x8, x9
00017ab0  b.ne     #0x17ac4
00017ab4  ldp      x28, x19, [sp, #0x100]
00017ab8  ldp      x29, x30, [sp, #0xf0]
00017abc  add      sp, sp, #0x110
00017ac0  ret      
00017ac4  bl       #0x1e020
00017ac8  sub      sp, sp, #0xe0
00017acc  stp      x29, x30, [sp, #0xa0]
00017ad0  add      x29, sp, #0xa0
00017ad4  stp      x24, x23, [sp, #0xb0]
00017ad8  stp      x22, x21, [sp, #0xc0]
00017adc  stp      x20, x19, [sp, #0xd0]
00017ae0  mov      w20, w3
00017ae4  mov      w21, w2
00017ae8  mov      w22, w1
00017aec  mrs      x24, tpidr_el0
00017af0  mov      w23, w0
00017af4  adrp     x1, #0x6000
00017af8  adrp     x2, #0x6000
00017afc  adrp     x3, #0x7000
00017b00  mov      w19, w4
00017b04  ldr      x8, [x24, #0x28]
00017b08  add      x1, x1, #0xf96
00017b0c  add      x2, x2, #0xb49
00017b10  add      x3, x3, #0xd73
00017b14  mov      w0, #3
00017b18  mov      w4, w23
00017b1c  mov      w5, w22
00017b20  mov      w6, w21
00017b24  mov      w7, w20
00017b28  stur     x8, [x29, #-8]
00017b2c  str      w19, [sp]
00017b30  bl       #0x1dac0
00017b34  movi     v0.2d, #0000000000000000
00017b38  add      x0, sp, #0x10
00017b3c  mov      w4, w23
00017b40  stp      q0, q0, [sp, #0x70]
00017b44  stp      q0, q0, [sp, #0x50]
00017b48  stp      q0, q0, [sp, #0x30]
00017b4c  stp      q0, q0, [sp, #0x10]
00017b50  bl       #0x17a24
00017b54  adrp     x0, #0x6000
00017b58  add      x1, sp, #0x10
00017b5c  add      x0, x0, #0xd91
00017b60  bl       #0x1de10
00017b64  movi     v0.2d, #0000000000000000
00017b68  add      x0, sp, #0x10
00017b6c  mov      w4, w22
00017b70  stp      q0, q0, [sp, #0x70]
00017b74  stp      q0, q0, [sp, #0x50]
00017b78  stp      q0, q0, [sp, #0x30]
00017b7c  stp      q0, q0, [sp, #0x10]
00017b80  bl       #0x17a24
00017b84  adrp     x0, #0x7000
00017b88  add      x1, sp, #0x10
00017b8c  add      x0, x0, #0x2e4
00017b90  bl       #0x1de10
00017b94  movi     v0.2d, #0000000000000000
00017b98  add      x0, sp, #0x10
00017b9c  mov      w4, w21
00017ba0  stp      q0, q0, [sp, #0x70]
00017ba4  stp      q0, q0, [sp, #0x50]
00017ba8  stp      q0, q0, [sp, #0x30]
00017bac  stp      q0, q0, [sp, #0x10]
00017bb0  bl       #0x17a24
00017bb4  adrp     x0, #0x6000
00017bb8  add      x1, sp, #0x10
00017bbc  add      x0, x0, #0x5d
00017bc0  bl       #0x1de10
00017bc4  movi     v0.2d, #0000000000000000
00017bc8  add      x0, sp, #0x10
00017bcc  mov      w4, w20
00017bd0  stp      q0, q0, [sp, #0x70]
00017bd4  stp      q0, q0, [sp, #0x50]
00017bd8  stp      q0, q0, [sp, #0x30]
00017bdc  stp      q0, q0, [sp, #0x10]
00017be0  bl       #0x17a24
00017be4  adrp     x0, #0x6000
00017be8  add      x1, sp, #0x10
00017bec  add      x0, x0, #0x6f
00017bf0  bl       #0x1de10
00017bf4  movi     v0.2d, #0000000000000000
00017bf8  add      x0, sp, #0x10
00017bfc  mov      w4, w19
00017c00  stp      q0, q0, [sp, #0x70]
00017c04  stp      q0, q0, [sp, #0x50]
00017c08  stp      q0, q0, [sp, #0x30]
00017c0c  stp      q0, q0, [sp, #0x10]
00017c10  bl       #0x17a24
00017c14  adrp     x0, #0x7000
00017c18  add      x1, sp, #0x10
00017c1c  add      x0, x0, #0xb1a
00017c20  bl       #0x1de10
00017c24  ldr      x8, [x24, #0x28]
00017c28  ldur     x9, [x29, #-8]
00017c2c  cmp      x8, x9
00017c30  b.ne     #0x17c4c
00017c34  ldp      x20, x19, [sp, #0xd0]
00017c38  ldp      x22, x21, [sp, #0xc0]
00017c3c  ldp      x24, x23, [sp, #0xb0]
00017c40  ldp      x29, x30, [sp, #0xa0]
00017c44  add      sp, sp, #0xe0
00017c48  ret      
00017c4c  bl       #0x1e020
00017c50  mov      w8, #0xb110
00017c54  cmp      w1, #1
00017c58  movk     w8, #2, lsl #16
00017c5c  b.eq     #0x17df4
00017c60  mov      w9, #0x76ff
00017c64  cmp      w2, #1
00017c68  movk     w9, #1, lsl #16
00017c6c  b.ne     #0x17cb4
00017c70  cmp      w0, w9
00017c74  b.le     #0x17cf8
00017c78  mov      w9, #0x621f
00017c7c  movk     w9, #5, lsl #16
00017c80  cmp      w0, w9
00017c84  b.gt     #0x17d58
00017c88  mov      w9, #0xb10f
00017c8c  movk     w9, #2, lsl #16
00017c90  cmp      w0, w9
00017c94  b.le     #0x17cdc
00017c98  mov      w9, #0xb110
00017c9c  movk     w9, #2, lsl #16
00017ca0  cmp      w0, w9
00017ca4  b.eq     #0x17df4
00017ca8  mov      w9, #0xee00
00017cac  movk     w9, #2, lsl #16
00017cb0  b        #0x17de0
00017cb4  cmp      w0, w9
00017cb8  b.le     #0x17cf8
00017cbc  mov      w9, #0x621f
00017cc0  movk     w9, #5, lsl #16
00017cc4  cmp      w0, w9
00017cc8  b.gt     #0x17d84
00017ccc  mov      w8, #0xb10f
00017cd0  movk     w8, #2, lsl #16
00017cd4  cmp      w0, w8
00017cd8  b.gt     #0x17e04
00017cdc  mov      w8, #0x7700
00017ce0  movk     w8, #1, lsl #16
00017ce4  cmp      w0, w8
00017ce8  b.eq     #0x17e28
00017cec  mov      w9, #0xf400
00017cf0  movk     w9, #1, lsl #16
00017cf4  b        #0x17de0
00017cf8  mov      w8, #0xac43
00017cfc  cmp      w0, w8
00017d00  b.le     #0x17d24
00017d04  mov      w8, #0xf9ff
00017d08  cmp      w0, w8
00017d0c  b.gt     #0x17db0
00017d10  mov      w8, #0xac44
00017d14  cmp      w0, w8
00017d18  b.eq     #0x17e28
00017d1c  mov      w9, #0xbb80
00017d20  b        #0x17e1c
00017d24  mov      w8, #0x2b11
00017d28  cmp      w0, w8
00017d2c  b.eq     #0x17dfc
00017d30  mov      w8, #0x5622
00017d34  cmp      w0, w8
00017d38  b.eq     #0x17dfc
00017d3c  mov      w8, #0xbb80
00017d40  mov      w9, #0x7d00
00017d44  cmp      w0, w9
00017d48  b.ne     #0x17df4
00017d4c  mov      w0, #0x7700
00017d50  movk     w0, #1, lsl #16
00017d54  ret      
00017d58  mov      w9, #0xc43f
00017d5c  movk     w9, #0xa, lsl #16
00017d60  cmp      w0, w9
00017d64  b.gt     #0x17dc8
00017d68  mov      w9, #0x6220
00017d6c  movk     w9, #5, lsl #16
00017d70  cmp      w0, w9
00017d74  b.eq     #0x17df4
00017d78  mov      w9, #0xdc00
00017d7c  movk     w9, #5, lsl #16
00017d80  b        #0x17de0
00017d84  mov      w9, #0xc43f
00017d88  movk     w9, #0xa, lsl #16
00017d8c  cmp      w0, w9
00017d90  b.gt     #0x17dc8
00017d94  mov      w8, #0x6220
00017d98  movk     w8, #5, lsl #16
00017d9c  cmp      w0, w8
00017da0  b.eq     #0x17e28
00017da4  mov      w9, #0xdc00
00017da8  movk     w9, #5, lsl #16
00017dac  b        #0x17e1c
00017db0  mov      w8, #0xfa00
00017db4  cmp      w0, w8
00017db8  b.eq     #0x17dec
00017dbc  mov      w9, #0x5888
00017dc0  movk     w9, #1, lsl #16
00017dc4  b        #0x17e1c
00017dc8  mov      w9, #0xc440
00017dcc  movk     w9, #0xa, lsl #16
00017dd0  cmp      w0, w9
00017dd4  b.eq     #0x17df4
00017dd8  mov      w9, #0xb800
00017ddc  movk     w9, #0xb, lsl #16
00017de0  mov      w8, #0xbb80
00017de4  cmp      w0, w9
00017de8  b.ne     #0x17df4
00017dec  mov      w8, #0xee00
00017df0  movk     w8, #2, lsl #16
00017df4  mov      w0, w8
00017df8  ret      
00017dfc  mov      w0, #0xac44
00017e00  b        #0x17e28
00017e04  mov      w8, #0xb110
00017e08  movk     w8, #2, lsl #16
00017e0c  cmp      w0, w8
00017e10  b.eq     #0x17e28
00017e14  mov      w9, #0xee00
00017e18  movk     w9, #2, lsl #16
00017e1c  mov      w8, #0xbb80
00017e20  cmp      w0, w9
00017e24  b.ne     #0x17df4
00017e28  ret      
00017e2c  mov      w8, w0
00017e30  mov      w0, #0xbb80
00017e34  mov      w9, #0x76ff
00017e38  movk     w9, #1, lsl #16
00017e3c  cmp      w8, w9
00017e40  b.le     #0x17e80
00017e44  mov      w9, #0x621f
00017e48  movk     w9, #5, lsl #16
00017e4c  cmp      w8, w9
00017e50  b.gt     #0x17eac
00017e54  mov      w9, #0xb10f
00017e58  movk     w9, #2, lsl #16
00017e5c  cmp      w8, w9
00017e60  b.gt     #0x17f08
00017e64  mov      w9, #0x7700
00017e68  movk     w9, #1, lsl #16
00017e6c  cmp      w8, w9
00017e70  b.eq     #0x17f40
00017e74  mov      w9, #0xf400
00017e78  movk     w9, #1, lsl #16
00017e7c  b        #0x17f60
00017e80  mov      w9, #0xac43
00017e84  cmp      w8, w9
00017e88  b.le     #0x17ed8
00017e8c  mov      w9, #0xf9ff
00017e90  cmp      w8, w9
00017e94  b.gt     #0x17f24
00017e98  mov      w9, #0xac44
00017e9c  cmp      w8, w9
00017ea0  b.eq     #0x17f40
00017ea4  mov      w9, #0xbb80
00017ea8  b        #0x17f38
00017eac  mov      w9, #0xc43f
00017eb0  movk     w9, #0xa, lsl #16
00017eb4  cmp      w8, w9
00017eb8  b.gt     #0x17f48
00017ebc  mov      w9, #0x6220
00017ec0  movk     w9, #5, lsl #16
00017ec4  cmp      w8, w9
00017ec8  b.eq     #0x17f40
00017ecc  mov      w9, #0xdc00
00017ed0  movk     w9, #5, lsl #16
00017ed4  b        #0x17f38
00017ed8  mov      w9, #0x2b11
00017edc  cmp      w8, w9
00017ee0  b.eq     #0x17f74
00017ee4  mov      w9, #0x5622
00017ee8  cmp      w8, w9
00017eec  b.eq     #0x17f74
00017ef0  mov      w9, #0x7d00
00017ef4  cmp      w8, w9
00017ef8  b.ne     #0x17f70
00017efc  mov      w0, #0x7700
00017f00  movk     w0, #1, lsl #16
00017f04  ret      
00017f08  mov      w9, #0xb110
00017f0c  movk     w9, #2, lsl #16
00017f10  cmp      w8, w9
00017f14  b.eq     #0x17f40
00017f18  mov      w9, #0xee00
00017f1c  movk     w9, #2, lsl #16
00017f20  b        #0x17f38
00017f24  mov      w9, #0xfa00
00017f28  cmp      w8, w9
00017f2c  b.eq     #0x17f68
00017f30  mov      w9, #0x5888
00017f34  movk     w9, #1, lsl #16
00017f38  cmp      w8, w9
00017f3c  b.ne     #0x17f70
00017f40  mov      w0, w8
00017f44  ret      
00017f48  mov      w9, #0xc440
00017f4c  movk     w9, #0xa, lsl #16
00017f50  cmp      w8, w9
00017f54  b.eq     #0x17f7c
00017f58  mov      w9, #0xb800
00017f5c  movk     w9, #0xb, lsl #16
00017f60  cmp      w8, w9
00017f64  b.ne     #0x17f70
00017f68  mov      w0, #0xee00
00017f6c  movk     w0, #2, lsl #16
00017f70  ret      
00017f74  mov      w0, #0xac44
00017f78  ret      
00017f7c  mov      w0, #0xb110
00017f80  movk     w0, #2, lsl #16
00017f84  ret      
00017f88  sub      sp, sp, #0xb0
00017f8c  stp      x29, x30, [sp, #0x90]
00017f90  add      x29, sp, #0x90
00017f94  str      x19, [sp, #0xa0]
00017f98  mrs      x19, tpidr_el0
00017f9c  adrp     x0, #0x6000
00017fa0  movi     v0.2d, #0000000000000000
00017fa4  adrp     x2, #0x6000
00017fa8  ldr      x8, [x19, #0x28]
00017fac  add      x0, x0, #0x2bf
00017fb0  add      x2, x2, #0xc4d
00017fb4  mov      x1, sp
00017fb8  stur     x8, [x29, #-8]
00017fbc  stp      q0, q0, [sp, #0x60]
00017fc0  stp      q0, q0, [sp, #0x40]
00017fc4  stp      q0, q0, [sp, #0x20]
00017fc8  stp      q0, q0, [sp]
00017fcc  bl       #0x1dc90
00017fd0  mov      x0, sp
00017fd4  bl       #0x1dca0
00017fd8  ldr      x8, [x19, #0x28]
00017fdc  ldur     x9, [x29, #-8]
00017fe0  cmp      x8, x9
00017fe4  b.ne     #0x17ff8
00017fe8  ldp      x29, x30, [sp, #0x90]
00017fec  ldr      x19, [sp, #0xa0]
00017ff0  add      sp, sp, #0xb0
00017ff4  ret      
00017ff8  bl       #0x1e020
00017ffc  sub      sp, sp, #0x140
00018000  stp      x29, x30, [sp, #0x110]
00018004  add      x29, sp, #0x110
00018008  stp      x28, x21, [sp, #0x120]
0001800c  stp      x20, x19, [sp, #0x130]
00018010  adrp     x19, #0x6000
00018014  mrs      x20, tpidr_el0
00018018  movi     v0.2d, #0000000000000000
0001801c  adrp     x0, #0x6000
00018020  add      x19, x19, #0x4b1
00018024  ldr      x8, [x20, #0x28]
00018028  add      x0, x0, #0x39
0001802c  add      x1, sp, #0x80
00018030  mov      x2, x19
00018034  mov      w21, #0x7274
00018038  stur     x8, [x29, #-8]
0001803c  movk     w21, #0x6575, lsl #16
00018040  stp      q0, q0, [sp, #0xe0]
00018044  stp      q0, q0, [sp, #0xc0]
00018048  stp      q0, q0, [sp, #0xa0]
0001804c  stp      q0, q0, [sp, #0x80]
00018050  stp      q0, q0, [sp, #0x60]
00018054  stp      q0, q0, [sp, #0x40]
00018058  stp      q0, q0, [sp, #0x20]
0001805c  stp      q0, q0, [sp]
00018060  bl       #0x1dc90
00018064  adrp     x0, #0x7000
00018068  mov      x1, sp
0001806c  add      x0, x0, #0xa14
00018070  mov      x2, x19
00018074  bl       #0x1dc90
00018078  ldr      w8, [sp, #0x80]
0001807c  ldrb     w9, [sp, #0x84]
00018080  eor      w8, w8, w21
00018084  orr      w8, w8, w9
00018088  cbnz     w8, #0x180a0
0001808c  ldr      w8, [sp]
00018090  ldrb     w9, [sp, #4]
00018094  eor      w8, w8, w21
00018098  orr      w8, w8, w9
0001809c  cbz      w8, #0x180cc
000180a0  ldr      w8, [sp, #0x80]
000180a4  mov      w10, #0x6166
000180a8  ldrh     w9, [sp, #0x84]
000180ac  movk     w10, #0x736c, lsl #16
000180b0  mov      w11, #0x65
000180b4  eor      w8, w8, w10
000180b8  eor      w9, w9, w11
000180bc  orr      w8, w8, w9
000180c0  cbz      w8, #0x180cc
000180c4  mov      w0, wzr
000180c8  b        #0x180d0
000180cc  mov      w0, #1
000180d0  ldr      x8, [x20, #0x28]
000180d4  ldur     x9, [x29, #-8]
000180d8  cmp      x8, x9
000180dc  b.ne     #0x180f4
000180e0  ldp      x20, x19, [sp, #0x130]
000180e4  ldp      x28, x21, [sp, #0x120]
000180e8  ldp      x29, x30, [sp, #0x110]
000180ec  add      sp, sp, #0x140
000180f0  ret      
000180f4  bl       #0x1e020
000180f8  sub      sp, sp, #0xb0
000180fc  stp      x29, x30, [sp, #0x90]
00018100  add      x29, sp, #0x90
00018104  str      x19, [sp, #0xa0]
00018108  mrs      x19, tpidr_el0
0001810c  adrp     x0, #0x7000
00018110  movi     v0.2d, #0000000000000000
00018114  adrp     x2, #0x6000
00018118  ldr      x8, [x19, #0x28]
0001811c  add      x0, x0, #0xd06
00018120  add      x2, x2, #0x4b1
00018124  mov      x1, sp
00018128  stur     x8, [x29, #-8]
0001812c  stp      q0, q0, [sp, #0x60]
00018130  stp      q0, q0, [sp, #0x40]
00018134  stp      q0, q0, [sp, #0x20]
00018138  stp      q0, q0, [sp]
0001813c  bl       #0x1dc90
00018140  ldr      w8, [sp]
00018144  mov      w10, #0x7274
00018148  ldrb     w9, [sp, #4]
0001814c  movk     w10, #0x6575, lsl #16
00018150  eor      w8, w8, w10
00018154  ldr      x10, [x19, #0x28]
00018158  orr      w8, w8, w9
0001815c  ldur     x9, [x29, #-8]
00018160  cmp      w8, #0
00018164  cset     w0, eq
00018168  cmp      x10, x9
0001816c  b.ne     #0x18180
00018170  ldp      x29, x30, [sp, #0x90]
00018174  ldr      x19, [sp, #0xa0]
00018178  add      sp, sp, #0xb0
0001817c  ret      
00018180  bl       #0x1e020
00018184  sub      sp, sp, #0xc0
00018188  stp      x29, x30, [sp, #0x90]
0001818c  add      x29, sp, #0x90
00018190  str      x21, [sp, #0xa0]
00018194  stp      x20, x19, [sp, #0xb0]
00018198  mrs      x20, tpidr_el0
0001819c  adrp     x0, #0x6000
000181a0  movi     v0.2d, #0000000000000000
000181a4  adrp     x2, #0x7000
000181a8  ldr      x8, [x20, #0x28]
000181ac  add      x0, x0, #0x6ca
000181b0  add      x2, x2, #0xb8a
000181b4  mov      x1, sp
000181b8  stur     x8, [x29, #-8]
000181bc  stp      q0, q0, [sp, #0x60]
000181c0  stp      q0, q0, [sp, #0x40]
000181c4  stp      q0, q0, [sp, #0x20]
000181c8  stp      q0, q0, [sp]
000181cc  bl       #0x1dc90
000181d0  mov      x10, #0x6175
000181d4  ldr      x8, [sp]
000181d8  movk     x10, #0x3263, lsl #16
000181dc  ldrb     w9, [sp, #8]
000181e0  movk     x10, #0x612c, lsl #32
000181e4  movk     x10, #0x6264, lsl #48
000181e8  eor      x8, x8, x10
000181ec  orr      x8, x8, x9
000181f0  cbz      x8, #0x18218
000181f4  ldr      w8, [sp]
000181f8  mov      w10, #0x6175
000181fc  ldrb     w9, [sp, #4]
00018200  movk     w10, #0x3263, lsl #16
00018204  eor      w8, w8, w10
00018208  orr      w8, w8, w9
0001820c  cbz      w8, #0x18218
00018210  mov      w19, wzr
00018214  b        #0x1823c
00018218  adrp     x1, #0x6000
0001821c  adrp     x2, #0x7000
00018220  adrp     x3, #0x6000
00018224  add      x1, x1, #0xf96
00018228  add      x2, x2, #0x1c4
0001822c  add      x3, x3, #0x4b7
00018230  mov      w0, #6
00018234  bl       #0x1dac0
00018238  mov      w19, #1
0001823c  adrp     x0, #0x6000
00018240  adrp     x2, #0x6000
00018244  add      x0, x0, #0x39
00018248  add      x2, x2, #0x4b1
0001824c  mov      x1, sp
00018250  mov      w21, #0x7274
00018254  movk     w21, #0x6575, lsl #16
00018258  bl       #0x1dc90
0001825c  ldr      w8, [sp]
00018260  ldrb     w9, [sp, #4]
00018264  eor      w8, w8, w21
00018268  orr      w8, w8, w9
0001826c  cbnz     w8, #0x18294
00018270  adrp     x1, #0x6000
00018274  adrp     x2, #0x5000
00018278  adrp     x3, #0x6000
0001827c  add      x1, x1, #0xf96
00018280  add      x2, x2, #0xee5
00018284  add      x3, x3, #0x4b7
00018288  mov      w0, #6
0001828c  bl       #0x1dac0
00018290  mov      w19, #1
00018294  adrp     x0, #0x7000
00018298  adrp     x2, #0x6000
0001829c  add      x0, x0, #0x899
000182a0  add      x2, x2, #0x4b1
000182a4  mov      x1, sp
000182a8  bl       #0x1dc90
000182ac  ldr      w8, [sp]
000182b0  ldrb     w9, [sp, #4]
000182b4  eor      w8, w8, w21
000182b8  orr      w8, w8, w9
000182bc  cbnz     w8, #0x182e4
000182c0  adrp     x1, #0x6000
000182c4  adrp     x2, #0x7000
000182c8  adrp     x3, #0x6000
000182cc  add      x1, x1, #0xf96
000182d0  add      x2, x2, #0xb28
000182d4  add      x3, x3, #0x4b7
000182d8  mov      w0, #6
000182dc  bl       #0x1dac0
000182e0  mov      w19, #1
000182e4  adrp     x0, #0x6000
000182e8  adrp     x2, #0x6000
000182ec  add      x0, x0, #0x19
000182f0  add      x2, x2, #0xc4d
000182f4  mov      x1, sp
000182f8  bl       #0x1dc90
000182fc  mov      x0, sp
00018300  bl       #0x1dca0
00018304  cmp      w0, #2
00018308  b.ne     #0x183c0
0001830c  adrp     x0, #0x7000
00018310  adrp     x2, #0x6000
00018314  add      x0, x0, #0xafb
00018318  add      x2, x2, #0xc4d
0001831c  mov      x1, sp
00018320  bl       #0x1dc90
00018324  ldr      w8, [sp]
00018328  mov      w9, #0x3244
0001832c  movk     w9, #0x50, lsl #16
00018330  cmp      w8, w9
00018334  b.eq     #0x18384
00018338  adrp     x0, #0x6000
0001833c  adrp     x2, #0x6000
00018340  add      x0, x0, #0x5cf
00018344  add      x2, x2, #0xc4d
00018348  mov      x1, sp
0001834c  bl       #0x1dc90
00018350  mov      x0, sp
00018354  bl       #0x1dca0
00018358  adrp     x1, #0x6000
0001835c  add      x1, x1, #0xf96
00018360  cbz      w0, #0x183a4
00018364  adrp     x2, #0x6000
00018368  adrp     x3, #0x6000
0001836c  add      x2, x2, #0x837
00018370  add      x3, x3, #0x4b7
00018374  mov      w0, #3
00018378  bl       #0x1dac0
0001837c  mov      w19, wzr
00018380  b        #0x183c0
00018384  adrp     x1, #0x6000
00018388  adrp     x2, #0x6000
0001838c  adrp     x3, #0x6000
00018390  add      x1, x1, #0xf96
00018394  add      x2, x2, #0x80
00018398  add      x3, x3, #0x4b7
0001839c  mov      w0, #6
000183a0  b        #0x183b8
000183a4  adrp     x2, #0x6000
000183a8  adrp     x3, #0x6000
000183ac  add      x2, x2, #0xda0
000183b0  add      x3, x3, #0x4b7
000183b4  mov      w0, #3
000183b8  bl       #0x1dac0
000183bc  mov      w19, #1
000183c0  ldr      x8, [x20, #0x28]
000183c4  ldur     x9, [x29, #-8]
000183c8  cmp      x8, x9
000183cc  b.ne     #0x183e8
000183d0  mov      w0, w19
000183d4  ldr      x21, [sp, #0xa0]
000183d8  ldp      x20, x19, [sp, #0xb0]
000183dc  ldp      x29, x30, [sp, #0x90]
000183e0  add      sp, sp, #0xc0
000183e4  ret      
000183e8  bl       #0x1e020
000183ec  sub      sp, sp, #0xb0
000183f0  stp      x29, x30, [sp, #0x90]
000183f4  add      x29, sp, #0x90
000183f8  str      x19, [sp, #0xa0]
000183fc  mrs      x19, tpidr_el0
00018400  adrp     x0, #0x6000
00018404  movi     v0.2d, #0000000000000000
00018408  adrp     x2, #0x7000
0001840c  ldr      x8, [x19, #0x28]
00018410  add      x0, x0, #0xc30
00018414  add      x2, x2, #0x729
00018418  mov      x1, sp
0001841c  stur     x8, [x29, #-8]
00018420  stp      q0, q0, [sp, #0x60]
00018424  stp      q0, q0, [sp, #0x40]
00018428  stp      q0, q0, [sp, #0x20]
0001842c  stp      q0, q0, [sp]
00018430  bl       #0x1dc90
00018434  mov      x0, sp
00018438  bl       #0x1dca0
0001843c  ldr      x8, [x19, #0x28]
00018440  ldur     x9, [x29, #-8]
00018444  cmp      x8, x9
00018448  b.ne     #0x1845c
0001844c  ldp      x29, x30, [sp, #0x90]
00018450  ldr      x19, [sp, #0xa0]
00018454  add      sp, sp, #0xb0
00018458  ret      
0001845c  bl       #0x1e020
00018460  sub      sp, sp, #0x140
00018464  stp      x29, x30, [sp, #0x110]
00018468  add      x29, sp, #0x110
0001846c  stp      x28, x21, [sp, #0x120]
00018470  stp      x20, x19, [sp, #0x130]
00018474  adrp     x19, #0x6000
00018478  mrs      x20, tpidr_el0
0001847c  movi     v0.2d, #0000000000000000
00018480  adrp     x0, #0x6000
00018484  add      x19, x19, #0x4b1
00018488  ldr      x8, [x20, #0x28]
0001848c  add      x0, x0, #0x39
00018490  add      x1, sp, #0x80
00018494  mov      x2, x19
00018498  mov      w21, #0x7274
0001849c  stur     x8, [x29, #-8]
000184a0  movk     w21, #0x6575, lsl #16
000184a4  stp      q0, q0, [sp, #0xe0]
000184a8  stp      q0, q0, [sp, #0xc0]
000184ac  stp      q0, q0, [sp, #0xa0]
000184b0  stp      q0, q0, [sp, #0x80]
000184b4  stp      q0, q0, [sp, #0x60]
000184b8  stp      q0, q0, [sp, #0x40]
000184bc  stp      q0, q0, [sp, #0x20]
000184c0  stp      q0, q0, [sp]
000184c4  bl       #0x1dc90
000184c8  adrp     x0, #0x7000
000184cc  mov      x1, sp
000184d0  add      x0, x0, #0xa14
000184d4  mov      x2, x19
000184d8  bl       #0x1dc90
000184dc  ldr      w8, [sp, #0x80]
000184e0  ldrb     w9, [sp, #0x84]
000184e4  eor      w8, w8, w21
000184e8  orr      w8, w8, w9
000184ec  cbz      w8, #0x184f8
000184f0  mov      w0, wzr
000184f4  b        #0x18510
000184f8  ldr      w8, [sp]
000184fc  ldrb     w9, [sp, #4]
00018500  eor      w8, w8, w21
00018504  orr      w8, w8, w9
00018508  cmp      w8, #0
0001850c  cset     w0, eq
00018510  ldr      x8, [x20, #0x28]
00018514  ldur     x9, [x29, #-8]
00018518  cmp      x8, x9
0001851c  b.ne     #0x18534
00018520  ldp      x20, x19, [sp, #0x130]
00018524  ldp      x28, x21, [sp, #0x120]
00018528  ldp      x29, x30, [sp, #0x110]
0001852c  add      sp, sp, #0x140
00018530  ret      
00018534  bl       #0x1e020
00018538  sub      sp, sp, #0xb0
0001853c  stp      x29, x30, [sp, #0x90]
00018540  add      x29, sp, #0x90
00018544  str      x19, [sp, #0xa0]
00018548  mrs      x19, tpidr_el0
0001854c  adrp     x0, #0x7000
00018550  movi     v0.2d, #0000000000000000
00018554  adrp     x2, #0x7000
00018558  ldr      x8, [x19, #0x28]
0001855c  add      x0, x0, #0x52e
00018560  add      x2, x2, #0
00018564  mov      x1, sp
00018568  stur     x8, [x29, #-8]
0001856c  stp      q0, q0, [sp, #0x60]
00018570  stp      q0, q0, [sp, #0x40]
00018574  stp      q0, q0, [sp, #0x20]
00018578  stp      q0, q0, [sp]
0001857c  bl       #0x1dc90
00018580  mov      x0, sp
00018584  bl       #0x1dca0
00018588  ldr      x8, [x19, #0x28]
0001858c  ldur     x9, [x29, #-8]
00018590  cmp      x8, x9
00018594  b.ne     #0x185a8
00018598  ldp      x29, x30, [sp, #0x90]
0001859c  ldr      x19, [sp, #0xa0]
000185a0  add      sp, sp, #0xb0
000185a4  ret      
000185a8  bl       #0x1e020
000185ac  sub      sp, sp, #0xb0
000185b0  stp      x29, x30, [sp, #0x90]
000185b4  add      x29, sp, #0x90
000185b8  str      x19, [sp, #0xa0]
000185bc  mrs      x19, tpidr_el0
000185c0  adrp     x0, #0x6000
000185c4  movi     v0.2d, #0000000000000000
000185c8  adrp     x2, #0x7000
000185cc  ldr      x8, [x19, #0x28]
000185d0  add      x0, x0, #0xb96
000185d4  add      x2, x2, #0
000185d8  mov      x1, sp
000185dc  stur     x8, [x29, #-8]
000185e0  stp      q0, q0, [sp, #0x60]
000185e4  stp      q0, q0, [sp, #0x40]
000185e8  stp      q0, q0, [sp, #0x20]
000185ec  stp      q0, q0, [sp]
000185f0  bl       #0x1dc90
000185f4  mov      x0, sp
000185f8  bl       #0x1dca0
000185fc  ldr      x8, [x19, #0x28]
00018600  ldur     x9, [x29, #-8]
00018604  cmp      x8, x9
00018608  b.ne     #0x1861c
0001860c  ldp      x29, x30, [sp, #0x90]
00018610  ldr      x19, [sp, #0xa0]
00018614  add      sp, sp, #0xb0
00018618  ret      
0001861c  bl       #0x1e020
00018620  sub      sp, sp, #0xb0
00018624  stp      x29, x30, [sp, #0x90]
00018628  add      x29, sp, #0x90
0001862c  str      x19, [sp, #0xa0]
00018630  mrs      x19, tpidr_el0
00018634  adrp     x0, #0x6000
00018638  movi     v0.2d, #0000000000000000
0001863c  adrp     x2, #0x6000
00018640  ldr      x8, [x19, #0x28]
00018644  add      x0, x0, #0x3ed
00018648  add      x2, x2, #0xc4d
0001864c  mov      x1, sp
00018650  stur     x8, [x29, #-8]
00018654  stp      q0, q0, [sp, #0x60]
00018658  stp      q0, q0, [sp, #0x40]
0001865c  stp      q0, q0, [sp, #0x20]
00018660  stp      q0, q0, [sp]
00018664  bl       #0x1dc90
00018668  mov      x0, sp
0001866c  bl       #0x1dca0
00018670  ldr      x8, [x19, #0x28]
00018674  cmp      w0, #1
00018678  ldur     x9, [x29, #-8]
0001867c  cset     w0, eq
00018680  cmp      x8, x9
00018684  b.ne     #0x18698
00018688  ldp      x29, x30, [sp, #0x90]
0001868c  ldr      x19, [sp, #0xa0]
00018690  add      sp, sp, #0xb0
00018694  ret      
00018698  bl       #0x1e020
0001869c  sub      sp, sp, #0xb0
000186a0  stp      x29, x30, [sp, #0x90]
000186a4  add      x29, sp, #0x90
000186a8  stp      x20, x19, [sp, #0xa0]
000186ac  mrs      x19, tpidr_el0
000186b0  adrp     x0, #0x7000
000186b4  movi     v0.2d, #0000000000000000
000186b8  adrp     x2, #0x6000
000186bc  ldr      x8, [x19, #0x28]
000186c0  add      x0, x0, #0x8e3
000186c4  add      x2, x2, #0xc4d
000186c8  mov      x1, sp
000186cc  stur     x8, [x29, #-8]
000186d0  stp      q0, q0, [sp, #0x60]
000186d4  stp      q0, q0, [sp, #0x40]
000186d8  stp      q0, q0, [sp, #0x20]
000186dc  stp      q0, q0, [sp]
000186e0  bl       #0x1dc90
000186e4  adrp     x1, #0x6000
000186e8  adrp     x2, #0x7000
000186ec  adrp     x3, #0x7000
000186f0  adrp     x4, #0x6000
000186f4  add      x1, x1, #0xf96
000186f8  add      x2, x2, #0xa2a
000186fc  add      x3, x3, #0x48e
00018700  add      x4, x4, #0x9a9
00018704  mov      x6, sp
00018708  mov      w0, #6
0001870c  mov      w5, #0x13
00018710  bl       #0x1dac0
00018714  ldp      x8, x9, [sp]
00018718  mov      x10, #0x6f63
0001871c  mov      x12, #0x6e65
00018720  movk     x10, #0x2e6d, lsl #16
00018724  movk     x12, #0x2e74, lsl #16
00018728  movk     x10, #0x6574, lsl #32
0001872c  ldur     x11, [sp, #0xb]
00018730  movk     x10, #0x636e, lsl #48
00018734  movk     x12, #0x7171, lsl #32
00018738  eor      x8, x8, x10
0001873c  mov      x10, #0x712e
00018740  movk     x10, #0x6d71, lsl #16
00018744  movk     x12, #0x756d, lsl #48
00018748  movk     x10, #0x7375, lsl #32
0001874c  eor      x9, x9, x12
00018750  movk     x10, #0x6369, lsl #48
00018754  orr      x8, x8, x9
00018758  eor      x10, x11, x10
0001875c  orr      x8, x8, x10
00018760  cmp      x8, #0
00018764  cset     w20, ne
00018768  cbnz     x8, #0x18794
0001876c  adrp     x1, #0x6000
00018770  adrp     x2, #0x7000
00018774  adrp     x3, #0x7000
00018778  adrp     x4, #0x6000
0001877c  add      x1, x1, #0xf96
00018780  add      x2, x2, #0xd16
00018784  add      x3, x3, #0x48e
00018788  add      x4, x4, #0x9a9
0001878c  mov      w0, #6
00018790  bl       #0x1dac0
00018794  ldr      x8, [x19, #0x28]
00018798  cmp      w20, #0
0001879c  ldur     x9, [x29, #-8]
000187a0  cset     w0, eq
000187a4  cmp      x8, x9
000187a8  b.ne     #0x187bc
000187ac  ldp      x20, x19, [sp, #0xa0]
000187b0  ldp      x29, x30, [sp, #0x90]
000187b4  add      sp, sp, #0xb0
000187b8  ret      
000187bc  bl       #0x1e020
000187c0  sub      sp, sp, #0xb0
000187c4  stp      x29, x30, [sp, #0x90]
000187c8  add      x29, sp, #0x90
000187cc  str      x19, [sp, #0xa0]
000187d0  mrs      x19, tpidr_el0
000187d4  adrp     x0, #0x6000
000187d8  movi     v0.2d, #0000000000000000
000187dc  adrp     x2, #0x6000
000187e0  ldr      x8, [x19, #0x28]
000187e4  add      x0, x0, #0x6d9
000187e8  add      x2, x2, #0x4b1
000187ec  mov      x1, sp
000187f0  stur     x8, [x29, #-8]
000187f4  stp      q0, q0, [sp, #0x60]
000187f8  stp      q0, q0, [sp, #0x40]
000187fc  stp      q0, q0, [sp, #0x20]
00018800  stp      q0, q0, [sp]
00018804  bl       #0x1dc90
00018808  ldr      w8, [sp]
0001880c  mov      w10, #0x7274
00018810  ldrb     w9, [sp, #4]
00018814  movk     w10, #0x6575, lsl #16
00018818  eor      w8, w8, w10
0001881c  ldr      x10, [x19, #0x28]
00018820  orr      w8, w8, w9
00018824  ldur     x9, [x29, #-8]
00018828  cmp      w8, #0
0001882c  cset     w0, eq
00018830  cmp      x10, x9
00018834  b.ne     #0x18848
00018838  ldp      x29, x30, [sp, #0x90]
0001883c  ldr      x19, [sp, #0xa0]
00018840  add      sp, sp, #0xb0
00018844  ret      
00018848  bl       #0x1e020
0001884c  sub      sp, sp, #0xb0
00018850  stp      x29, x30, [sp, #0x90]
00018854  add      x29, sp, #0x90
00018858  str      x19, [sp, #0xa0]
0001885c  mrs      x19, tpidr_el0
00018860  adrp     x0, #0x6000
00018864  movi     v0.2d, #0000000000000000
00018868  adrp     x2, #0x6000
0001886c  ldr      x8, [x19, #0x28]
00018870  add      x0, x0, #0x601
00018874  add      x2, x2, #0xc4d
00018878  mov      x1, sp
0001887c  stur     x8, [x29, #-8]
00018880  stp      q0, q0, [sp, #0x60]
00018884  stp      q0, q0, [sp, #0x40]
00018888  stp      q0, q0, [sp, #0x20]
0001888c  stp      q0, q0, [sp]
00018890  bl       #0x1dc90
00018894  mov      x0, sp
00018898  bl       #0x1dca0
0001889c  ldr      x8, [x19, #0x28]
000188a0  ldur     x9, [x29, #-8]
000188a4  cmp      x8, x9
000188a8  b.ne     #0x188bc
000188ac  ldp      x29, x30, [sp, #0x90]
000188b0  ldr      x19, [sp, #0xa0]
000188b4  add      sp, sp, #0xb0
000188b8  ret      
000188bc  bl       #0x1e020
000188c0  stp      x29, x30, [sp, #-0x40]!
000188c4  str      x23, [sp, #0x10]
000188c8  mov      x29, sp
000188cc  stp      x22, x21, [sp, #0x20]
000188d0  stp      x20, x19, [sp, #0x30]
000188d4  adds     w8, w2, w4
000188d8  b.vs     #0x18944
000188dc  mov      w21, w4
000188e0  mov      x19, x3
000188e4  mov      x20, x0
000188e8  cmp      w8, w1
000188ec  b.le     #0x18924
000188f0  subs     w23, w1, w2
000188f4  b.vs     #0x18948
000188f8  sxtw     x22, w23
000188fc  add      x1, x20, w2, sxtw
00018900  mov      x0, x19
00018904  mov      x2, x22
00018908  bl       #0x1e040
0001890c  subs     w8, w21, w23
00018910  b.vs     #0x18948
00018914  add      x0, x19, x22
00018918  sxtw     x2, w8
0001891c  mov      x1, x20
00018920  b        #0x18930
00018924  add      x1, x20, w2, sxtw
00018928  sxtw     x2, w21
0001892c  mov      x0, x19
00018930  ldp      x20, x19, [sp, #0x30]
00018934  ldp      x22, x21, [sp, #0x20]
00018938  ldr      x23, [sp, #0x10]
0001893c  ldp      x29, x30, [sp], #0x40
00018940  b        #0x1e040
00018944  bl       #0x1daf0
00018948  bl       #0x1dba0
0001894c  stp      x29, x30, [sp, #-0x40]!
00018950  str      x23, [sp, #0x10]
00018954  mov      x29, sp
00018958  stp      x22, x21, [sp, #0x20]
0001895c  stp      x20, x19, [sp, #0x30]
00018960  adds     w8, w2, w4
00018964  b.vs     #0x189d0
00018968  mov      w21, w4
0001896c  mov      x19, x3
00018970  mov      x20, x0
00018974  cmp      w8, w1
00018978  b.le     #0x189b0
0001897c  subs     w23, w1, w2
00018980  b.vs     #0x189d4
00018984  sxtw     x22, w23
00018988  add      x0, x20, w2, sxtw
0001898c  mov      x1, x19
00018990  mov      x2, x22
00018994  bl       #0x1e040
00018998  subs     w8, w21, w23
0001899c  b.vs     #0x189d4
000189a0  add      x1, x19, x22
000189a4  sxtw     x2, w8
000189a8  mov      x0, x20
000189ac  b        #0x189bc
000189b0  add      x0, x20, w2, sxtw
000189b4  sxtw     x2, w21
000189b8  mov      x1, x19
000189bc  ldp      x20, x19, [sp, #0x30]
000189c0  ldp      x22, x21, [sp, #0x20]
000189c4  ldr      x23, [sp, #0x10]
000189c8  ldp      x29, x30, [sp], #0x40
000189cc  b        #0x1e040
000189d0  bl       #0x1daf0
000189d4  bl       #0x1dba0
000189d8  mov      w8, w0
000189dc  mov      w0, #1
000189e0  mov      w9, #0x5887
000189e4  movk     w9, #1, lsl #16
000189e8  cmp      w8, w9
000189ec  b.gt     #0x18a0c
000189f0  mov      w9, #0xac44
000189f4  cmp      w8, w9
000189f8  b.eq     #0x18a08
000189fc  mov      w9, #0xbb80
00018a00  cmp      w8, w9
00018a04  b.ne     #0x18a2c
00018a08  ret      
00018a0c  mov      w9, #0x5888
00018a10  movk     w9, #1, lsl #16
00018a14  cmp      w8, w9
00018a18  b.eq     #0x18a08
00018a1c  mov      w9, #0x7700
00018a20  movk     w9, #1, lsl #16
00018a24  cmp      w8, w9
00018a28  b.eq     #0x18a08
00018a2c  mov      w0, wzr
00018a30  ret      
00018a34  mov      w8, w0
00018a38  mov      w0, wzr
00018a3c  mov      w9, #0xedff
00018a40  movk     w9, #2, lsl #16
00018a44  cmp      w8, w9
00018a48  b.gt     #0x18a88
00018a4c  mov      w9, #0x5887
00018a50  movk     w9, #1, lsl #16
00018a54  cmp      w8, w9
00018a58  b.le     #0x18ac8
00018a5c  mov      w9, #0x5888
00018a60  movk     w9, #1, lsl #16
00018a64  cmp      w8, w9
00018a68  b.eq     #0x18afc
00018a6c  mov      w9, #0x7700
00018a70  movk     w9, #1, lsl #16
00018a74  cmp      w8, w9
00018a78  b.eq     #0x18afc
00018a7c  mov      w9, #0xb110
00018a80  movk     w9, #2, lsl #16
00018a84  b        #0x18af4
00018a88  mov      w9, #0xdbff
00018a8c  movk     w9, #5, lsl #16
00018a90  cmp      w8, w9
00018a94  b.le     #0x18adc
00018a98  mov      w9, #0xdc00
00018a9c  movk     w9, #5, lsl #16
00018aa0  cmp      w8, w9
00018aa4  b.eq     #0x18afc
00018aa8  mov      w9, #0xb800
00018aac  movk     w9, #0xb, lsl #16
00018ab0  cmp      w8, w9
00018ab4  b.eq     #0x18b00
00018ab8  mov      w9, #0xc440
00018abc  movk     w9, #0xa, lsl #16
00018ac0  cmp      w8, w9
00018ac4  b        #0x18b00
00018ac8  mov      w9, #0xac44
00018acc  cmp      w8, w9
00018ad0  b.eq     #0x18afc
00018ad4  mov      w9, #0xbb80
00018ad8  b        #0x18af4
00018adc  mov      w9, #0xee00
00018ae0  movk     w9, #2, lsl #16
00018ae4  cmp      w8, w9
00018ae8  b.eq     #0x18afc
00018aec  mov      w9, #0x6220
00018af0  movk     w9, #5, lsl #16
00018af4  cmp      w8, w9
00018af8  b.ne     #0x18b00
00018afc  ret      
00018b00  mov      w0, #1
00018b04  ret      
00018b08  mov      w8, #0xbb80
00018b0c  mov      w9, #0x76ff
00018b10  movk     w9, #1, lsl #16
00018b14  cmp      w0, w9
00018b18  b.le     #0x18b58
00018b1c  mov      w9, #0x621f
00018b20  movk     w9, #5, lsl #16
00018b24  cmp      w0, w9
00018b28  b.gt     #0x18b84
00018b2c  mov      w9, #0xb10f
00018b30  movk     w9, #2, lsl #16
00018b34  cmp      w0, w9
00018b38  b.gt     #0x18be0
00018b3c  mov      w9, #0x7700
00018b40  movk     w9, #1, lsl #16
00018b44  cmp      w0, w9
00018b48  b.eq     #0x18c18
00018b4c  mov      w9, #0xf400
00018b50  movk     w9, #1, lsl #16
00018b54  b        #0x18c38
00018b58  mov      w9, #0xac43
00018b5c  cmp      w0, w9
00018b60  b.le     #0x18bb0
00018b64  mov      w9, #0xf9ff
00018b68  cmp      w0, w9
00018b6c  b.gt     #0x18bfc
00018b70  mov      w9, #0xac44
00018b74  cmp      w0, w9
00018b78  b.eq     #0x18c18
00018b7c  mov      w9, #0xbb80
00018b80  b        #0x18c10
00018b84  mov      w9, #0xc43f
00018b88  movk     w9, #0xa, lsl #16
00018b8c  cmp      w0, w9
00018b90  b.gt     #0x18c20
00018b94  mov      w9, #0x6220
00018b98  movk     w9, #5, lsl #16
00018b9c  cmp      w0, w9
00018ba0  b.eq     #0x18c18
00018ba4  mov      w9, #0xdc00
00018ba8  movk     w9, #5, lsl #16
00018bac  b        #0x18c10
00018bb0  mov      w9, #0x2b11
00018bb4  cmp      w0, w9
00018bb8  b.eq     #0x18c48
00018bbc  mov      w9, #0x5622
00018bc0  cmp      w0, w9
00018bc4  b.eq     #0x18c48
00018bc8  mov      w9, #0x7d00
00018bcc  cmp      w0, w9
00018bd0  b.ne     #0x18c58
00018bd4  mov      w8, #0x7700
00018bd8  movk     w8, #1, lsl #16
00018bdc  b        #0x18c58
00018be0  mov      w9, #0xb110
00018be4  movk     w9, #2, lsl #16
00018be8  cmp      w0, w9
00018bec  b.eq     #0x18c18
00018bf0  mov      w9, #0xee00
00018bf4  movk     w9, #2, lsl #16
00018bf8  b        #0x18c10
00018bfc  mov      w9, #0xfa00
00018c00  cmp      w0, w9
00018c04  b.eq     #0x18c40
00018c08  mov      w9, #0x5888
00018c0c  movk     w9, #1, lsl #16
00018c10  cmp      w0, w9
00018c14  b.ne     #0x18c58
00018c18  mov      w8, w0
00018c1c  b        #0x18c58
00018c20  mov      w9, #0xc440
00018c24  movk     w9, #0xa, lsl #16
00018c28  cmp      w0, w9
00018c2c  b.eq     #0x18c50
00018c30  mov      w9, #0xb800
00018c34  movk     w9, #0xb, lsl #16
00018c38  cmp      w0, w9
00018c3c  b.ne     #0x18c58
00018c40  mov      w8, #0xee00
00018c44  b        #0x18c54
00018c48  mov      w8, #0xac44
00018c4c  b        #0x18c58
00018c50  mov      w8, #0xb110
00018c54  movk     w8, #2, lsl #16
00018c58  cmp      w1, #0
00018c5c  csel     w0, w1, w8, gt
00018c60  ret      
00018c64  sub      sp, sp, #0xb0
00018c68  stp      x29, x30, [sp, #0x90]
00018c6c  add      x29, sp, #0x90
00018c70  str      x19, [sp, #0xa0]
00018c74  mrs      x19, tpidr_el0
00018c78  adrp     x0, #0x6000
00018c7c  ldr      x8, [x19, #0x28]
00018c80  adrp     x2, #0x6000
00018c84  movi     v0.2d, #0000000000000000
00018c88  add      x0, x0, #0x3ff
00018c8c  add      x2, x2, #0xc4d
00018c90  mov      x1, sp
00018c94  stur     x8, [x29, #-8]
00018c98  adrp     x8, #0xed9000
00018c9c  add      x8, x8, #0x428
00018ca0  stp      q0, q0, [sp, #0x60]
00018ca4  stp      q0, q0, [sp, #0x40]
00018ca8  stp      q0, q0, [sp, #0x20]
00018cac  stp      q0, q0, [sp]
00018cb0  str      wzr, [x8]
00018cb4  strb     wzr, [x8, #4]
00018cb8  bl       #0x1dc90
00018cbc  mov      x0, sp
00018cc0  bl       #0x1dca0
00018cc4  cmp      w0, #1
00018cc8  b.ne     #0x18cd8
00018ccc  adrp     x8, #0xed9000
00018cd0  mov      w9, #1
00018cd4  strb     w9, [x8, #0x428]
00018cd8  adrp     x0, #0x7000
00018cdc  adrp     x2, #0x6000
00018ce0  add      x0, x0, #0xde
00018ce4  add      x2, x2, #0xc4d
00018ce8  mov      x1, sp
00018cec  bl       #0x1dc90
00018cf0  mov      x0, sp
00018cf4  bl       #0x1dca0
00018cf8  cmp      w0, #1
00018cfc  b.ne     #0x18d0c
00018d00  adrp     x8, #0xed9000
00018d04  mov      w9, #1
00018d08  strb     w9, [x8, #0x429]
00018d0c  adrp     x0, #0x7000
00018d10  adrp     x2, #0x6000
00018d14  add      x0, x0, #0xbd0
00018d18  add      x2, x2, #0xc4d
00018d1c  mov      x1, sp
00018d20  bl       #0x1dc90
00018d24  mov      x0, sp
00018d28  bl       #0x1dca0
00018d2c  cmp      w0, #1
00018d30  b.ne     #0x18d40
00018d34  adrp     x8, #0xed9000
00018d38  mov      w9, #1
00018d3c  strb     w9, [x8, #0x42a]
00018d40  adrp     x0, #0x7000
00018d44  adrp     x2, #0x6000
00018d48  add      x0, x0, #0x7f5
00018d4c  add      x2, x2, #0xc4d
00018d50  mov      x1, sp
00018d54  bl       #0x1dc90
00018d58  mov      x0, sp
00018d5c  bl       #0x1dca0
00018d60  cmp      w0, #1
00018d64  b.ne     #0x18d74
00018d68  adrp     x8, #0xed9000
00018d6c  mov      w9, #1
00018d70  strb     w9, [x8, #0x42b]
00018d74  adrp     x0, #0x6000
00018d78  adrp     x2, #0x6000
00018d7c  add      x0, x0, #0x6ff
00018d80  add      x2, x2, #0xc4d
00018d84  mov      x1, sp
00018d88  bl       #0x1dc90
00018d8c  mov      x0, sp
00018d90  bl       #0x1dca0
00018d94  cmp      w0, #1
00018d98  b.ne     #0x18da8
00018d9c  adrp     x8, #0xed9000
00018da0  mov      w9, #1
00018da4  strb     w9, [x8, #0x42c]
00018da8  ldr      x8, [x19, #0x28]
00018dac  ldur     x9, [x29, #-8]
00018db0  cmp      x8, x9
00018db4  b.ne     #0x18dc8
00018db8  ldp      x29, x30, [sp, #0x90]
00018dbc  ldr      x19, [sp, #0xa0]
00018dc0  add      sp, sp, #0xb0
00018dc4  ret      
00018dc8  bl       #0x1e020
00018dcc  adrp     x8, #0xed9000
00018dd0  ldrb     w0, [x8, #0x428]
00018dd4  ret      
00018dd8  adrp     x8, #0xed9000
00018ddc  ldrb     w0, [x8, #0x429]
00018de0  ret      
00018de4  adrp     x8, #0xed9000
00018de8  ldrb     w0, [x8, #0x42a]
00018dec  ret      
00018df0  adrp     x8, #0xed9000
00018df4  ldrb     w0, [x8, #0x42b]
00018df8  ret      
00018dfc  adrp     x8, #0xed9000
00018e00  ldrb     w0, [x8, #0x42c]
00018e04  ret      
00018e08  stp      x29, x30, [sp, #-0x30]!
00018e0c  str      x21, [sp, #0x10]
00018e10  mov      x29, sp
00018e14  stp      x20, x19, [sp, #0x20]
00018e18  adrp     x8, #0x1f000
00018e1c  ldr      x8, [x8, #0x3e8]
00018e20  ldr      x19, [x8]
00018e24  cbz      x19, #0x18e6c
00018e28  mov      x20, x0
00018e2c  sxtw     x21, w1
00018e30  adrp     x1, #0x1f000
00018e34  mov      x0, #0x6f55
00018e38  movk     x0, #0x79b8, lsl #16
00018e3c  movk     x0, #0x423e, lsl #32
00018e40  ldr      x1, [x1, #0x3e0]
00018e44  movk     x0, #0xd5c1, lsl #48
00018e48  bl       #0x1de70
00018e4c  mov      x0, x20
00018e50  mov      x3, x19
00018e54  ldp      x20, x19, [sp, #0x20]
00018e58  mov      x2, x21
00018e5c  mov      w1, #1
00018e60  ldr      x21, [sp, #0x10]
00018e64  ldp      x29, x30, [sp], #0x30
00018e68  b        #0x1de60
00018e6c  ldp      x20, x19, [sp, #0x20]
00018e70  ldr      x21, [sp, #0x10]
00018e74  ldp      x29, x30, [sp], #0x30
00018e78  ret      
00018e7c  sub      sp, sp, #0xc0
00018e80  stp      x29, x30, [sp, #0x90]
00018e84  add      x29, sp, #0x90
00018e88  stp      x22, x21, [sp, #0xa0]
00018e8c  stp      x20, x19, [sp, #0xb0]
00018e90  mov      w19, w0
00018e94  mrs      x21, tpidr_el0
00018e98  movi     v0.2d, #0000000000000000
00018e9c  ldr      x8, [x21, #0x28]
00018ea0  mov      x0, sp
00018ea4  mov      w3, w19
00018ea8  stur     x8, [x29, #-8]
00018eac  stp      q0, q0, [sp, #0x60]
00018eb0  stp      q0, q0, [sp, #0x40]
00018eb4  stp      q0, q0, [sp, #0x20]
00018eb8  stp      q0, q0, [sp]
00018ebc  bl       #0x18fc4
00018ec0  adrp     x22, #0x1f000
00018ec4  ldr      x22, [x22, #0x3e8]
00018ec8  ldr      x0, [x22]
00018ecc  cbz      x0, #0x18ee0
00018ed0  bl       #0x1de20
00018ed4  mov      x0, sp
00018ed8  str      xzr, [x22]
00018edc  bl       #0x1de30
00018ee0  adrp     x1, #0x7000
00018ee4  mov      x0, sp
00018ee8  add      x1, x1, #0x905
00018eec  bl       #0x1de40
00018ef0  str      x0, [x22]
00018ef4  cbz      x0, #0x18f44
00018ef8  mov      x20, x0
00018efc  mov      w8, #0x7700
00018f00  movk     w8, #1, lsl #16
00018f04  cmp      w19, w8
00018f08  b.eq     #0x18f68
00018f0c  mov      w8, #0x5888
00018f10  movk     w8, #1, lsl #16
00018f14  cmp      w19, w8
00018f18  b.ne     #0x18f9c
00018f1c  adrp     x1, #0x1f000
00018f20  mov      x0, #0x6f55
00018f24  movk     x0, #0x79b8, lsl #16
00018f28  movk     x0, #0x423e, lsl #32
00018f2c  ldr      x1, [x1, #0x3e0]
00018f30  movk     x0, #0xd5c1, lsl #48
00018f34  bl       #0x1de70
00018f38  adrp     x0, #0x1f000
00018f3c  ldr      x0, [x0, #0x3f0]
00018f40  b        #0x18f8c
00018f44  adrp     x2, #0x7000
00018f48  adrp     x3, #0x5000
00018f4c  add      x2, x2, #0xbf4
00018f50  add      x3, x3, #0xf27
00018f54  mov      x4, sp
00018f58  mov      w0, #6
00018f5c  mov      x1, xzr
00018f60  bl       #0x1dac0
00018f64  b        #0x18f9c
00018f68  adrp     x1, #0x1f000
00018f6c  mov      x0, #0x6f55
00018f70  movk     x0, #0x79b8, lsl #16
00018f74  movk     x0, #0x423e, lsl #32
00018f78  ldr      x1, [x1, #0x3e0]
00018f7c  movk     x0, #0xd5c1, lsl #48
00018f80  bl       #0x1de70
00018f84  adrp     x0, #0x1f000
00018f88  ldr      x0, [x0, #0x3f8]
00018f8c  mov      w1, #1
00018f90  mov      w2, #0x2c
00018f94  mov      x3, x20
00018f98  bl       #0x1de60
00018f9c  ldr      x8, [x21, #0x28]
00018fa0  ldur     x9, [x29, #-8]
00018fa4  cmp      x8, x9
00018fa8  b.ne     #0x18fc0
00018fac  ldp      x20, x19, [sp, #0xb0]
00018fb0  ldp      x22, x21, [sp, #0xa0]
00018fb4  ldp      x29, x30, [sp, #0x90]
00018fb8  add      sp, sp, #0xc0
00018fbc  ret      
00018fc0  bl       #0x1e020
00018fc4  sub      sp, sp, #0x120
00018fc8  stp      x29, x30, [sp, #0x100]
00018fcc  add      x29, sp, #0x100
00018fd0  stp      x28, x19, [sp, #0x110]
00018fd4  stp      x5, x6, [x29, #-0x68]
00018fd8  mov      x10, sp
00018fdc  stp      x3, x4, [x29, #-0x78]
00018fe0  mov      x11, #-0x28
00018fe4  stur     x7, [x29, #-0x58]
00018fe8  add      x9, x29, #0x20
00018fec  stp      q0, q1, [sp]
00018ff0  add      x10, x10, #0x80
00018ff4  stp      q2, q3, [sp, #0x20]
00018ff8  movk     x11, #0xff80, lsl #32
00018ffc  stp      q4, q5, [sp, #0x40]
00019000  adrp     x3, #0x6000
00019004  stp      q6, q7, [sp, #0x60]
00019008  mrs      x19, tpidr_el0
0001900c  ldr      x8, [x19, #0x28]
00019010  add      x3, x3, #0xdf9
00019014  movi     v0.2d, #0000000000000000
00019018  sub      x4, x29, #0x50
0001901c  mov      w1, wzr
00019020  mov      w2, #0x80
00019024  stur     x8, [x29, #-8]
00019028  sub      x8, x29, #0x78
0001902c  add      x8, x8, #0x28
00019030  stp      q0, q0, [x29, #-0x30]
00019034  stp      x10, x11, [x29, #-0x20]
00019038  stp      x9, x8, [x29, #-0x30]
0001903c  ldp      q0, q1, [x29, #-0x30]
00019040  stp      q0, q1, [x29, #-0x50]
00019044  bl       #0x1de80
00019048  ldr      x8, [x19, #0x28]
0001904c  ldur     x9, [x29, #-8]
00019050  cmp      x8, x9
00019054  b.ne     #0x19068
00019058  ldp      x28, x19, [sp, #0x110]
0001905c  ldp      x29, x30, [sp, #0x100]
00019060  add      sp, sp, #0x120
00019064  ret      
00019068  bl       #0x1e020
0001906c  sub      sp, sp, #0xb0
00019070  stp      x29, x30, [sp, #0x50]
00019074  add      x29, sp, #0x50
00019078  stp      x28, x27, [sp, #0x60]
0001907c  stp      x26, x25, [sp, #0x70]
00019080  stp      x24, x23, [sp, #0x80]
00019084  stp      x22, x21, [sp, #0x90]
00019088  stp      x20, x19, [sp, #0xa0]
0001908c  adrp     x9, #0x1f000
00019090  mov      w4, #8
00019094  mov      w8, #0xb110
00019098  movk     w8, #2, lsl #16
0001909c  ldr      x9, [x9, #0x408]
000190a0  cmp      w3, w8
000190a4  str      x0, [x9, #0xa8]
000190a8  str      w3, [x9]
000190ac  b.eq     #0x190d8
000190b0  mov      w8, #0x6220
000190b4  movk     w8, #5, lsl #16
000190b8  cmp      w3, w8
000190bc  b.eq     #0x190d8
000190c0  mov      w8, #0xc440
000190c4  mov      w10, #0x10
000190c8  movk     w8, #0xa, lsl #16
000190cc  cmp      w3, w8
000190d0  mov      w8, #4
000190d4  csel     w4, w10, w8, eq
000190d8  mov      x8, xzr
000190dc  cmp      w8, w2
000190e0  b.ge     #0x19118
000190e4  add      x10, x0, x8
000190e8  cmn      w8, #4
000190ec  add      x8, x8, #4
000190f0  ldrb     w11, [x10]
000190f4  ldrb     w12, [x10, #1]
000190f8  ldrb     w13, [x10, #2]
000190fc  ldrb     w14, [x10, #3]
00019100  strb     w11, [x10, #2]
00019104  strb     w12, [x10]
00019108  strb     w13, [x10, #3]
0001910c  strb     w14, [x10, #1]
00019110  b.vc     #0x190dc
00019114  bl       #0x1daf0
00019118  cmp      w2, #0
0001911c  adrp     x23, #0x1f000
00019120  cinc     w8, w2, lt
00019124  stp      x1, x0, [sp]
00019128  asr      w20, w8, #1
0001912c  adrp     x22, #0xeda000
00019130  ldp      x11, x8, [x9, #0x30]
00019134  cmp      w20, #0
00019138  mov      x10, xzr
0001913c  csel     w21, w20, wzr, gt
00019140  mov      w7, #-0xffffffff80000000
00019144  add      x22, x22, #0xc38
00019148  stur     x8, [x29, #-0x18]
0001914c  ldr      x8, [x9, #0x50]
00019150  str      x8, [sp, #0x10]
00019154  ldr      x23, [x23, #0x400]
00019158  str      w20, [sp, #0x24]
0001915c  str      x2, [sp, #0x28]
00019160  stur     w4, [x29, #-0x1c]
00019164  str      x21, [sp, #0x18]
00019168  b        #0x19178
0001916c  add      x10, x10, #1
00019170  cmp      x10, #2
00019174  b.eq     #0x198b4
00019178  mov      w8, #0x28
0001917c  nop      
00019180  adr      x12, #0xa270
00019184  cmp      w2, #2
00019188  madd     x14, x10, x8, x9
0001918c  add      x8, x9, x10, lsl #3
00019190  mov      x25, x14
00019194  str      x12, [x25, #0x60]!
00019198  ldr      x8, [x8, #0x40]
0001919c  str      x8, [x14, #0x68]!
000191a0  mov      x26, x14
000191a4  mov      w8, #0x20
000191a8  mov      x24, x14
000191ac  strh     w8, [x26, #-0xe]!
000191b0  nop      
000191b4  adr      x8, #0x208a4
000191b8  strb     w4, [x24, #-0x10]!
000191bc  str      x8, [x14, #8]
000191c0  nop      
000191c4  adr      x8, #0x208f4
000191c8  str      x8, [x14, #0x10]
000191cc  b.lt     #0x19568
000191d0  add      x8, x9, x10, lsl #2
000191d4  mov      x27, xzr
000191d8  add      x28, x8, #0x24
000191dc  ldr      x8, [sp, #8]
000191e0  add      x30, x8, x10
000191e4  ldr      w8, [x28]
000191e8  adds     w5, w8, #0x20
000191ec  b.hs     #0x19114
000191f0  and      w12, w5, #0xf
000191f4  add      x8, x9, x10, lsl #4
000191f8  ldrb     w13, [x30]
000191fc  add      x15, x8, x12
00019200  subs     w12, w5, #6
00019204  strb     w13, [x15, #4]
00019208  b.lo     #0x19a30
0001920c  and      w12, w12, #0xf
00019210  mov      w17, wzr
00019214  add      x8, x8, x12
00019218  mov      w16, wzr
0001921c  mov      x15, xzr
00019220  mov      w0, w5
00019224  ldrb     w12, [x8, #4]
00019228  ldrb     w1, [x23, x12]
0001922c  subs     w12, w5, #0xb
00019230  cset     w13, lo
00019234  strb     w1, [x8, #4]
00019238  b        #0x19260
0001923c  adds     w8, w16, w17
00019240  b.vs     #0x19114
00019244  add      x17, x15, #1
00019248  cmp      x17, #6
0001924c  b.eq     #0x19310
00019250  subs     w0, w5, w17
00019254  mov      w16, w8
00019258  mov      x15, x17
0001925c  b.lo     #0x19a30
00019260  cbnz     w13, #0x19a30
00019264  adds     w8, w12, w17
00019268  b.hs     #0x19114
0001926c  and      w17, w0, #0xf
00019270  add      x0, x9, x10, lsl #4
00019274  add      x17, x0, x17
00019278  and      w8, w8, #0xf
0001927c  add      x0, x9, x10, lsl #4
00019280  add      x8, x0, x8
00019284  add      x0, x22, x15, lsl #10
00019288  ldrb     w17, [x17, #4]
0001928c  ldrb     w1, [x8, #4]
00019290  ldr      w8, [x0, x17, lsl #2]
00019294  ldr      w0, [x0, x1, lsl #2]
00019298  cmp      w8, #1
0001929c  b.lt     #0x192b4
000192a0  mov      w17, #0x7fffffff
000192a4  sub      w1, w17, w8
000192a8  cmp      w1, w0
000192ac  b.ge     #0x192c8
000192b0  b        #0x192d0
000192b4  mov      w17, #-0xffffffff80000000
000192b8  cmp      w8, #0
000192bc  sub      w1, w17, w8
000192c0  ccmp     w1, w0, #4, ne
000192c4  b.gt     #0x192d0
000192c8  adds     w17, w8, w0
000192cc  b.vs     #0x19114
000192d0  cmp      w16, #1
000192d4  b.lt     #0x192ec
000192d8  mov      w8, #0x7fffffff
000192dc  sub      w0, w8, w16
000192e0  cmp      w0, w17
000192e4  b.ge     #0x1923c
000192e8  b        #0x19244
000192ec  cbz      w16, #0x1923c
000192f0  sub      w8, w7, w16
000192f4  cmp      w8, w17
000192f8  b.le     #0x1923c
000192fc  add      x17, x15, #1
00019300  mov      w8, #-0xffffffff80000000
00019304  cmp      x17, #6
00019308  b.ne     #0x19250
0001930c  b        #0x1932c
00019310  tbnz     w8, #0x1f, #0x1932c
00019314  cbz      w8, #0x19440
00019318  mov      w6, #1
0001931c  lsl      w19, w8, #1
00019320  tbz      w19, #0x1f, #0x19340
00019324  mov      w8, #0x42800000
00019328  b        #0x1952c
0001932c  negs     w8, w8
00019330  b.vs     #0x19a34
00019334  mov      w6, wzr
00019338  lsl      w19, w8, #1
0001933c  tbnz     w19, #0x1f, #0x19324
00019340  lsl      w19, w8, #2
00019344  tbnz     w19, #0x1f, #0x19448
00019348  lsl      w19, w8, #3
0001934c  tbnz     w19, #0x1f, #0x19450
00019350  lsl      w19, w8, #4
00019354  tbnz     w19, #0x1f, #0x19458
00019358  lsl      w19, w8, #5
0001935c  tbnz     w19, #0x1f, #0x19460
00019360  lsl      w19, w8, #6
00019364  tbnz     w19, #0x1f, #0x19468
00019368  lsl      w19, w8, #7
0001936c  tbnz     w19, #0x1f, #0x19470
00019370  lsl      w19, w8, #8
00019374  tbnz     w19, #0x1f, #0x19478
00019378  lsl      w19, w8, #9
0001937c  tbnz     w19, #0x1f, #0x19480
00019380  lsl      w19, w8, #0xa
00019384  tbnz     w19, #0x1f, #0x19488
00019388  lsl      w19, w8, #0xb
0001938c  tbnz     w19, #0x1f, #0x19490
00019390  lsl      w19, w8, #0xc
00019394  tbnz     w19, #0x1f, #0x19498
00019398  lsl      w19, w8, #0xd
0001939c  tbnz     w19, #0x1f, #0x194a0
000193a0  lsl      w19, w8, #0xe
000193a4  tbnz     w19, #0x1f, #0x194a8
000193a8  lsl      w19, w8, #0xf
000193ac  tbnz     w19, #0x1f, #0x194b0
000193b0  lsl      w19, w8, #0x10
000193b4  tbnz     w19, #0x1f, #0x194b8
000193b8  lsl      w19, w8, #0x11
000193bc  tbnz     w19, #0x1f, #0x194c0
000193c0  lsl      w19, w8, #0x12
000193c4  tbnz     w19, #0x1f, #0x194c8
000193c8  lsl      w19, w8, #0x13
000193cc  tbnz     w19, #0x1f, #0x194d0
000193d0  lsl      w19, w8, #0x14
000193d4  tbnz     w19, #0x1f, #0x194d8
000193d8  lsl      w19, w8, #0x15
000193dc  tbnz     w19, #0x1f, #0x194e0
000193e0  lsl      w19, w8, #0x16
000193e4  tbnz     w19, #0x1f, #0x194e8
000193e8  lsl      w19, w8, #0x17
000193ec  tbnz     w19, #0x1f, #0x194f0
000193f0  lsl      w19, w8, #0x18
000193f4  tbnz     w19, #0x1f, #0x194f8
000193f8  lsl      w19, w8, #0x19
000193fc  tbnz     w19, #0x1f, #0x19500
00019400  lsl      w19, w8, #0x1a
00019404  tbnz     w19, #0x1f, #0x19508
00019408  lsl      w19, w8, #0x1b
0001940c  tbnz     w19, #0x1f, #0x19510
00019410  lsl      w19, w8, #0x1c
00019414  tbnz     w19, #0x1f, #0x19518
00019418  lsl      w19, w8, #0x1d
0001941c  tbnz     w19, #0x1f, #0x19520
00019420  lsl      w19, w8, #0x1e
00019424  tbnz     w19, #0x1f, #0x19528
00019428  lsl      w19, w8, #0x1f
0001942c  mov      w8, #0x33800000
00019430  cmp      w19, #0
00019434  mov      w12, #0x33000000
00019438  csel     w8, w12, w8, eq
0001943c  b        #0x1952c
00019440  movi     d0, #0000000000000000
00019444  b        #0x19544
00019448  mov      w8, #0x42000000
0001944c  b        #0x1952c
00019450  mov      w8, #0x41800000
00019454  b        #0x1952c
00019458  mov      w8, #0x41000000
0001945c  b        #0x1952c
00019460  mov      w8, #0x40800000
00019464  b        #0x1952c
00019468  mov      w8, #0x40000000
0001946c  b        #0x1952c
00019470  mov      w8, #0x3f800000
00019474  b        #0x1952c
00019478  mov      w8, #0x3f000000
0001947c  b        #0x1952c
00019480  mov      w8, #0x3e800000
00019484  b        #0x1952c
00019488  mov      w8, #0x3e000000
0001948c  b        #0x1952c
00019490  mov      w8, #0x3d800000
00019494  b        #0x1952c
00019498  mov      w8, #0x3d000000
0001949c  b        #0x1952c
000194a0  mov      w8, #0x3c800000
000194a4  b        #0x1952c
000194a8  mov      w8, #0x3c000000
000194ac  b        #0x1952c
000194b0  mov      w8, #0x3b800000
000194b4  b        #0x1952c
000194b8  mov      w8, #0x3b000000
000194bc  b        #0x1952c
000194c0  mov      w8, #0x3a800000
000194c4  b        #0x1952c
000194c8  mov      w8, #0x3a000000
000194cc  b        #0x1952c
000194d0  mov      w8, #0x39800000
000194d4  b        #0x1952c
000194d8  mov      w8, #0x39000000
000194dc  b        #0x1952c
000194e0  mov      w8, #0x38800000
000194e4  b        #0x1952c
000194e8  mov      w8, #0x38000000
000194ec  b        #0x1952c
000194f0  mov      w8, #0x37800000
000194f4  b        #0x1952c
000194f8  mov      w8, #0x37000000
000194fc  b        #0x1952c
00019500  mov      w8, #0x36800000
00019504  b        #0x1952c
00019508  mov      w8, #0x36000000
0001950c  b        #0x1952c
00019510  mov      w8, #0x35800000
00019514  b        #0x1952c
00019518  mov      w8, #0x35000000
0001951c  b        #0x1952c
00019520  mov      w8, #0x34800000
00019524  b        #0x1952c
00019528  mov      w8, #0x34000000
0001952c  ubfx     w12, w19, #8, #0x17
00019530  cmp      w6, #0
00019534  orr      w8, w12, w8
00019538  orr      w12, w8, #0x80000000
0001953c  csel     w8, w8, w12, ne
00019540  fmov     s0, w8
00019544  adds     w8, w5, #1
00019548  b.hs     #0x19114
0001954c  and      w8, w8, #0xf
00019550  add      x30, x30, #2
00019554  str      w8, [x28]
00019558  str      s0, [x11, x27, lsl #2]
0001955c  add      x27, x27, #1
00019560  cmp      x27, x21
00019564  b.ne     #0x191e4
00019568  ldrh     w19, [x26]
0001956c  subs     w13, w19, #1
00019570  b.lo     #0x19a30
00019574  ldrb     w8, [x24]
00019578  stur     x14, [x29, #-8]
0001957c  ldr      x3, [x14]
00019580  stur     w13, [x29, #-0xc]
00019584  cmp      w20, w8
00019588  b.hs     #0x195cc
0001958c  ldur     x8, [x29, #-8]
00019590  ldur     w5, [x29, #-0xc]
00019594  ldur     w4, [x29, #-0x1c]
00019598  ldr      x17, [x8]
0001959c  cmp      w5, #4
000195a0  b.hs     #0x19750
000195a4  adrp     x23, #0x1f000
000195a8  ldr      x2, [sp, #0x28]
000195ac  ldr      w20, [sp, #0x24]
000195b0  mov      x12, x17
000195b4  ldr      x21, [sp, #0x18]
000195b8  mov      w17, #0x7800
000195bc  ldr      x23, [x23, #0x400]
000195c0  mov      x13, x3
000195c4  movk     w17, #0x46ff, lsl #16
000195c8  b        #0x197e8
000195cc  lsr      w26, w19, #2
000195d0  udiv     w15, w20, w8
000195d4  ldr      x25, [x25]
000195d8  sub      w27, w26, #1
000195dc  add      x17, x27, #1
000195e0  and      w28, w19, #3
000195e4  and      x23, x17, #0x1fffffff8
000195e8  lsl      x30, x27, #2
000195ec  add      x12, x25, w27, uxtw #4
000195f0  add      x0, x3, w13, uxtw #2
000195f4  add      x16, x12, #0x10
000195f8  sub      w13, w26, w23
000195fc  lsl      x1, x23, #2
00019600  add      x20, x25, x23, lsl #4
00019604  add      x5, x25, #0x40
00019608  mov      x12, x11
0001960c  ldur     x2, [x29, #-0x18]
00019610  b        #0x19628
00019614  ldrb     w8, [x24]
00019618  subs     w15, w15, #1
0001961c  str      s0, [x2], #4
00019620  add      x3, x3, x8, lsl #2
00019624  b.eq     #0x1958c
00019628  ldrb     w8, [x24]
0001962c  ldr      s0, [x12], #4
00019630  subs     w8, w8, #1
00019634  str      s0, [x0], #4
00019638  b.lo     #0x19a30
0001963c  cbnz     w8, #0x1962c
00019640  movi     d0, #0000000000000000
00019644  mov      x8, x3
00019648  mov      x4, x25
0001964c  cmp      w19, #4
00019650  b.lo     #0x19714
00019654  movi     d0, #0000000000000000
00019658  mov      w8, w26
0001965c  mov      x4, x25
00019660  mov      x6, x3
00019664  cmp      w27, #7
00019668  b.lo     #0x196e8
0001966c  movi     v0.2d, #0000000000000000
00019670  add      x6, x3, x1, lsl #2
00019674  movi     v1.2d, #0000000000000000
00019678  add      x4, x3, #0x40
0001967c  mov      x21, x23
00019680  mov      x8, x5
00019684  sub      x14, x8, #0x40
00019688  ld4      {v16.4s, v17.4s, v18.4s, v19.4s}, [x8]
0001968c  add      x8, x8, #0x80
00019690  subs     x21, x21, #8
00019694  ld4      {v2.4s, v3.4s, v4.4s, v5.4s}, [x14]
00019698  sub      x14, x4, #0x40
0001969c  ld4      {v20.4s, v21.4s, v22.4s, v23.4s}, [x14]
000196a0  ld4      {v24.4s, v25.4s, v26.4s, v27.4s}, [x4]
000196a4  add      x4, x4, #0x80
000196a8  fmla     v0.4s, v2.4s, v20.4s
000196ac  fmla     v0.4s, v3.4s, v21.4s
000196b0  fmla     v1.4s, v16.4s, v24.4s
000196b4  fmla     v0.4s, v4.4s, v22.4s
000196b8  fmla     v1.4s, v17.4s, v25.4s
000196bc  fmla     v0.4s, v5.4s, v23.4s
000196c0  fmla     v1.4s, v18.4s, v26.4s
000196c4  fmla     v1.4s, v19.4s, v27.4s
000196c8  b.ne     #0x19684
000196cc  fadd     v0.4s, v1.4s, v0.4s
000196d0  mov      w8, w13
000196d4  mov      x4, x20
000196d8  cmp      x17, x23
000196dc  faddp    v0.4s, v0.4s, v0.4s
000196e0  faddp    s0, v0.2s
000196e4  b.eq     #0x19708
000196e8  ldr      q1, [x4], #0x10
000196ec  ldr      q2, [x6], #0x10
000196f0  subs     w8, w8, #1
000196f4  fmul     v1.4s, v2.4s, v1.4s
000196f8  faddp    v1.4s, v1.4s, v0.4s
000196fc  faddp    s1, v1.2s
00019700  fadd     s0, s0, s1
00019704  b.ne     #0x196e8
00019708  add      x8, x3, #0x10
0001970c  mov      x4, x16
00019710  add      x8, x8, x30, lsl #2
00019714  cbz      w28, #0x19614
00019718  ldr      s1, [x4]
0001971c  cmp      w28, #1
00019720  ldr      s2, [x8]
00019724  fmadd    s0, s2, s1, s0
00019728  b.eq     #0x19614
0001972c  ldr      s1, [x4, #4]
00019730  cmp      w28, #2
00019734  ldr      s2, [x8, #4]
00019738  fmadd    s0, s2, s1, s0
0001973c  b.eq     #0x19614
00019740  ldr      s1, [x4, #8]
00019744  ldr      s2, [x8, #8]
00019748  fmadd    s0, s2, s1, s0
0001974c  b        #0x19614
00019750  adrp     x23, #0x1f000
00019754  lsr      w8, w5, #2
00019758  sub      w12, w8, #1
0001975c  ldr      x2, [sp, #0x28]
00019760  ldr      w20, [sp, #0x24]
00019764  cmp      w12, #7
00019768  ldr      x21, [sp, #0x18]
0001976c  ldr      x23, [x23, #0x400]
00019770  b.lo     #0x19798
00019774  lsl      x13, x12, #4
00019778  add      x14, x3, x13
0001977c  add      x14, x14, #0x10
00019780  cmp      x17, x14
00019784  b.hs     #0x19850
00019788  add      x13, x17, x13
0001978c  add      x13, x13, #0x10
00019790  cmp      x3, x13
00019794  b.hs     #0x19850
00019798  mov      x12, x17
0001979c  mov      w17, #0x7800
000197a0  mov      x13, x3
000197a4  movk     w17, #0x46ff, lsl #16
000197a8  ldr      s0, [x13]
000197ac  add      x16, x13, #0x10
000197b0  add      x15, x12, #0x10
000197b4  subs     w8, w8, #1
000197b8  str      s0, [x12]
000197bc  ldr      s0, [x13, #4]
000197c0  str      s0, [x12, #4]
000197c4  ldr      s0, [x13, #8]
000197c8  str      s0, [x12, #8]
000197cc  ldr      s0, [x13, #0xc]
000197d0  mov      x13, x16
000197d4  str      s0, [x12, #0xc]
000197d8  mov      x12, x15
000197dc  b.ne     #0x197a8
000197e0  mov      x13, x16
000197e4  mov      x12, x15
000197e8  ands     w8, w5, #3
000197ec  b.eq     #0x19818
000197f0  ldr      s0, [x13]
000197f4  cmp      w8, #1
000197f8  str      s0, [x12]
000197fc  b.eq     #0x19818
00019800  ldr      s0, [x13, #4]
00019804  cmp      w8, #2
00019808  str      s0, [x12, #4]
0001980c  b.eq     #0x19818
00019810  ldr      s0, [x13, #8]
00019814  str      s0, [x12, #8]
00019818  sdiv     w8, w20, w4
0001981c  cmp      w8, #1
00019820  b.lt     #0x1916c
00019824  ldr      x12, [sp, #0x10]
00019828  ldur     x13, [x29, #-0x18]
0001982c  add      x12, x12, x10, lsl #1
00019830  ldr      s0, [x13], #4
00019834  fmov     s1, w17
00019838  subs     w8, w8, #1
0001983c  fmul     s0, s0, s1
00019840  fcvtzs   w14, s0
00019844  strh     w14, [x12], #4
00019848  b.ne     #0x19830
0001984c  b        #0x1916c
00019850  add      x15, x12, #1
00019854  add      x0, x3, #0x40
00019858  and      x16, x15, #0x1fffffff8
0001985c  lsl      x13, x16, #4
00019860  sub      w8, w8, w16
00019864  add      x12, x17, x13
00019868  add      x13, x3, x13
0001986c  add      x17, x17, #0x40
00019870  mov      x1, x16
00019874  ldp      q1, q0, [x0, #-0x40]
00019878  subs     x1, x1, #8
0001987c  ldp      q3, q2, [x0, #-0x20]
00019880  ldp      q5, q4, [x0]
00019884  ldp      q7, q6, [x0, #0x20]
00019888  add      x0, x0, #0x80
0001988c  stp      q3, q2, [x17, #-0x20]
00019890  stp      q1, q0, [x17, #-0x40]
00019894  stp      q7, q6, [x17, #0x20]
00019898  stp      q5, q4, [x17], #0x80
0001989c  b.ne     #0x19874
000198a0  mov      w17, #0x7800
000198a4  cmp      x15, x16
000198a8  movk     w17, #0x46ff, lsl #16
000198ac  b.ne     #0x197a8
000198b0  b        #0x197e8
000198b4  sbfiz    x8, x2, #2, #0x20
000198b8  cmp      x8, w8, sxtw
000198bc  b.ne     #0x19a38
000198c0  adds     w8, w8, w8
000198c4  ldr      x21, [sp, #8]
000198c8  b.vs     #0x19a38
000198cc  sdiv     w19, w8, w4
000198d0  mov      x0, x21
000198d4  ldr      x1, [sp, #0x10]
000198d8  add      w8, w19, #3
000198dc  cmp      w19, #0
000198e0  csel     w20, w8, w19, lt
000198e4  asr      w2, w20, #2
000198e8  bl       #0x1e040
000198ec  sbfx     x8, x20, #2, #0x1e
000198f0  ldr      x17, [sp]
000198f4  cmp      w19, #4
000198f8  b.lt     #0x19970
000198fc  sub      x10, x8, #1
00019900  cmp      x10, #0xe
00019904  b.lo     #0x19934
00019908  add      x9, x8, #1
0001990c  and      x9, x9, #0xfffffffffffffffe
00019910  add      x9, x21, x9
00019914  cmp      x9, x17
00019918  b.ls     #0x19994
0001991c  lsl      x9, x8, #1
00019920  add      x9, x9, #2
00019924  and      x9, x9, #0xfffffffffffffffc
00019928  add      x9, x17, x9
0001992c  cmp      x9, x21
00019930  b.ls     #0x19994
00019934  mov      x9, xzr
00019938  mov      x12, xzr
0001993c  mov      x10, x21
00019940  add      x12, x12, x17
00019944  add      x11, x21, #1
00019948  add      x12, x12, #1
0001994c  sturh    wzr, [x12, #-1]
00019950  ldrb     w13, [x10], #2
00019954  strb     w13, [x12, #1]
00019958  ldrb     w13, [x11, x9]
0001995c  add      x9, x9, #2
00019960  cmp      x9, x8
00019964  strb     w13, [x12, #2]
00019968  add      x12, x12, #4
0001996c  b.lt     #0x1994c
00019970  ldp      x20, x19, [sp, #0xa0]
00019974  lsl      w0, w8, #1
00019978  ldp      x22, x21, [sp, #0x90]
0001997c  ldp      x24, x23, [sp, #0x80]
00019980  ldp      x26, x25, [sp, #0x70]
00019984  ldp      x28, x27, [sp, #0x60]
00019988  ldp      x29, x30, [sp, #0x50]
0001998c  add      sp, sp, #0xb0
00019990  ret      
00019994  lsr      x9, x10, #1
00019998  cmp      x10, #0x1e
0001999c  b.hs     #0x199e8
000199a0  mov      x11, xzr
000199a4  add      x13, x9, #1
000199a8  add      x15, x17, x11, lsl #2
000199ac  and      x14, x13, #0xfffffffffffffff8
000199b0  add      x16, x21, x11, lsl #1
000199b4  movi     v0.2d, #0000000000000000
000199b8  lsl      x9, x14, #1
000199bc  lsl      x12, x14, #2
000199c0  add      x10, x21, x9
000199c4  sub      x11, x11, x14
000199c8  ld2      {v2.8b, v3.8b}, [x16], #16
000199cc  fmov     d1, d0
000199d0  adds     x11, x11, #8
000199d4  st4      {v0.8b, v1.8b, v2.8b, v3.8b}, [x15], #32
000199d8  b.ne     #0x199c8
000199dc  cmp      x13, x14
000199e0  b.ne     #0x19940
000199e4  b        #0x19970
000199e8  add      x10, x9, #1
000199ec  mov      x13, x21
000199f0  and      x11, x10, #0xfffffffffffffff0
000199f4  mov      x14, x17
000199f8  movi     v0.2d, #0000000000000000
000199fc  mov      x12, x11
00019a00  ld2      {v2.16b, v3.16b}, [x13], #32
00019a04  mov      v1.16b, v0.16b
00019a08  subs     x12, x12, #0x10
00019a0c  st4      {v0.16b, v1.16b, v2.16b, v3.16b}, [x14], #64
00019a10  b.ne     #0x19a00
00019a14  cmp      x10, x11
00019a18  b.eq     #0x19970
00019a1c  tbnz     w10, #3, #0x199a4
00019a20  lsl      x9, x11, #1
00019a24  lsl      x12, x11, #2
00019a28  add      x10, x21, x9
00019a2c  b        #0x19940
00019a30  bl       #0x1dba0
00019a34  bl       #0x1de90
00019a38  bl       #0x1db90
00019a3c  stp      x29, x30, [sp, #-0x20]!
00019a40  str      x19, [sp, #0x10]
00019a44  mov      x29, sp
00019a48  adrp     x1, #0x6000
00019a4c  adrp     x2, #0x7000
00019a50  adrp     x3, #0x5000
00019a54  add      x1, x1, #0xe15
00019a58  add      x2, x2, #0x30a
00019a5c  add      x3, x3, #0xf3c
00019a60  mov      w0, #3
00019a64  bl       #0x1dac0
00019a68  adrp     x8, #0x7000
00019a6c  movi     v0.2s, #7
00019a70  movi     v1.2s, #2
00019a74  adrp     x15, #0xa000
00019a78  movi     v2.2d, #0xffffffffffffffff
00019a7c  mov      x9, xzr
00019a80  ldr      d3, [x8, #0xe70]
00019a84  adrp     x8, #0xed9000
00019a88  mov      w10, #0x30
00019a8c  mov      w11, #8
00019a90  mov      w12, #5
00019a94  mov      w13, #2
00019a98  mov      w14, #7
00019a9c  add      x15, x15, #0x2f0
00019aa0  add      x8, x8, #0x438
00019aa4  cmp      w10, #8
00019aa8  mov      x16, xzr
00019aac  csel     w17, w10, w11, lt
00019ab0  sub      w1, w12, w9
00019ab4  sub      x0, x17, #1
00019ab8  cmp      x10, x0
00019abc  csel     x0, x10, x0, lo
00019ac0  add      x2, x0, #1
00019ac4  mvn      x4, x0
00019ac8  and      x3, x2, #1
00019acc  tst      x2, #1
00019ad0  csel     x3, x13, x3, eq
00019ad4  sub      x2, x2, x3
00019ad8  add      x3, x4, x3
00019adc  cbz      w17, #0x19af4
00019ae0  cmp      x0, #2
00019ae4  b.hs     #0x19afc
00019ae8  movi     d4, #0000000000000000
00019aec  mov      x4, xzr
00019af0  b        #0x19b48
00019af4  movi     d4, #0000000000000000
00019af8  b        #0x19b7c
00019afc  dup      v5.2s, w16
00019b00  fmov     d6, d3
00019b04  movi     v4.2d, #0000000000000000
00019b08  mov      x4, x3
00019b0c  mov      x5, x15
00019b10  sub      v7.2s, v6.2s, v0.2s
00019b14  add      v6.2s, v6.2s, v1.2s
00019b18  ldr      q16, [x5], #0x10
00019b1c  adds     x4, x4, #2
00019b20  ushl     v7.2s, v5.2s, v7.2s
00019b24  shl      v7.2s, v7.2s, #1
00019b28  and      v7.8b, v7.8b, v1.8b
00019b2c  add      v7.2s, v7.2s, v2.2s
00019b30  sshll    v7.2d, v7.2s, #0
00019b34  scvtf    v7.2d, v7.2d
00019b38  fmla     v4.2d, v7.2d, v16.2d
00019b3c  b.ne     #0x19b10
00019b40  faddp    d4, v4.2d
00019b44  mov      x4, x2
00019b48  sub      w5, w14, w4
00019b4c  cmp      x10, x4
00019b50  b.eq     #0x19d88
00019b54  lsr      w6, w16, w5
00019b58  ldr      d6, [x15, x4, lsl #3]
00019b5c  ubfiz    w6, w6, #1, #1
00019b60  add      x4, x4, #1
00019b64  sub      w6, w6, #1
00019b68  sub      w5, w5, #1
00019b6c  cmp      x17, x4
00019b70  scvtf    d5, w6
00019b74  fmadd    d4, d6, d5, d4
00019b78  b.ne     #0x19b4c
00019b7c  cmp      w1, #5
00019b80  b.hi     #0x19d88
00019b84  fcvt     s4, d4
00019b88  add      x4, x8, x1, lsl #10
00019b8c  str      s4, [x4, x16, lsl #2]
00019b90  add      x16, x16, #1
00019b94  cmp      x16, #0x100
00019b98  b.ne     #0x19adc
00019b9c  add      x9, x9, #1
00019ba0  sub      x10, x10, #8
00019ba4  add      x15, x15, #0x40
00019ba8  cmp      x9, #6
00019bac  b.ne     #0x19aa4
00019bb0  adrp     x9, #0xeda000
00019bb4  mov      x10, xzr
00019bb8  add      x9, x9, #0xc38
00019bbc  add      x11, x8, x10
00019bc0  ldp      q0, q1, [x11]
00019bc4  add      x11, x9, x10
00019bc8  add      x10, x10, #0x20
00019bcc  cmp      x10, #0x400
00019bd0  fcvtzs   v0.4s, v0.4s, #0x18
00019bd4  fcvtzs   v1.4s, v1.4s, #0x18
00019bd8  stp      q0, q1, [x11]
00019bdc  b.ne     #0x19bbc
00019be0  mov      x10, xzr
00019be4  add      x11, x8, x10
00019be8  ldr      q0, [x11, #0x400]
00019bec  ldr      q1, [x11, #0x410]
00019bf0  add      x11, x9, x10
00019bf4  add      x10, x10, #0x20
00019bf8  fcvtzs   v0.4s, v0.4s, #0x18
00019bfc  cmp      x10, #0x400
00019c00  fcvtzs   v1.4s, v1.4s, #0x18
00019c04  str      q0, [x11, #0x400]
00019c08  str      q1, [x11, #0x410]
00019c0c  b.ne     #0x19be4
00019c10  mov      x10, xzr
00019c14  add      x11, x8, x10
00019c18  ldr      q0, [x11, #0x800]
00019c1c  ldr      q1, [x11, #0x810]
00019c20  add      x11, x9, x10
00019c24  add      x10, x10, #0x20
00019c28  fcvtzs   v0.4s, v0.4s, #0x18
00019c2c  cmp      x10, #0x400
00019c30  fcvtzs   v1.4s, v1.4s, #0x18
00019c34  str      q0, [x11, #0x800]
00019c38  str      q1, [x11, #0x810]
00019c3c  b.ne     #0x19c14
00019c40  mov      x10, xzr
00019c44  add      x11, x8, x10
00019c48  ldr      q0, [x11, #0xc00]
00019c4c  ldr      q1, [x11, #0xc10]
00019c50  add      x11, x9, x10
00019c54  add      x10, x10, #0x20
00019c58  fcvtzs   v0.4s, v0.4s, #0x18
00019c5c  cmp      x10, #0x400
00019c60  fcvtzs   v1.4s, v1.4s, #0x18
00019c64  str      q0, [x11, #0xc00]
00019c68  str      q1, [x11, #0xc10]
00019c6c  b.ne     #0x19c44
00019c70  mov      x10, xzr
00019c74  add      x11, x8, x10
00019c78  ldr      q0, [x11, #0x1000]
00019c7c  ldr      q1, [x11, #0x1010]
00019c80  add      x11, x9, x10
00019c84  add      x10, x10, #0x20
00019c88  fcvtzs   v0.4s, v0.4s, #0x18
00019c8c  cmp      x10, #0x400
00019c90  fcvtzs   v1.4s, v1.4s, #0x18
00019c94  str      q0, [x11, #0x1000]
00019c98  str      q1, [x11, #0x1010]
00019c9c  b.ne     #0x19c74
00019ca0  mov      x10, #-0x400
00019ca4  add      x11, x8, x10
00019ca8  ldr      q0, [x11, #0x1800]
00019cac  ldr      q1, [x11, #0x1810]
00019cb0  add      x11, x9, x10
00019cb4  adds     x10, x10, #0x20
00019cb8  fcvtzs   v0.4s, v0.4s, #0x18
00019cbc  fcvtzs   v1.4s, v1.4s, #0x18
00019cc0  str      q0, [x11, #0x1800]
00019cc4  str      q1, [x11, #0x1810]
00019cc8  b.ne     #0x19ca4
00019ccc  adrp     x19, #0x1f000
00019cd0  ldr      x19, [x19, #0x408]
00019cd4  ldr      x0, [x19, #0x30]
00019cd8  cbz      x0, #0x19d00
00019cdc  bl       #0x1dae0
00019ce0  ldr      x0, [x19, #0x38]
00019ce4  bl       #0x1dae0
00019ce8  ldr      x0, [x19, #0x40]
00019cec  bl       #0x1dae0
00019cf0  ldr      x0, [x19, #0x48]
00019cf4  bl       #0x1dae0
00019cf8  ldr      x0, [x19, #0x50]
00019cfc  bl       #0x1dae0
00019d00  mov      w0, #1
00019d04  mov      w1, #0x8000
00019d08  bl       #0x1e050
00019d0c  str      x0, [x19, #0x30]
00019d10  mov      w0, #1
00019d14  mov      w1, #0x8000
00019d18  bl       #0x1e050
00019d1c  str      x0, [x19, #0x38]
00019d20  mov      w0, #1
00019d24  mov      w1, #0x8100
00019d28  bl       #0x1e050
00019d2c  str      x0, [x19, #0x40]
00019d30  mov      w0, #1
00019d34  mov      w1, #0x8100
00019d38  bl       #0x1e050
00019d3c  str      x0, [x19, #0x48]
00019d40  mov      w0, #1
00019d44  mov      w1, #0x8000
00019d48  bl       #0x1e050
00019d4c  movi     v0.2d, #0000000000000000
00019d50  mov      x8, x0
00019d54  adrp     x1, #0x6000
00019d58  adrp     x2, #0x6000
00019d5c  adrp     x3, #0x5000
00019d60  mov      w0, #3
00019d64  str      x8, [x19, #0x50]
00019d68  add      x1, x1, #0xe15
00019d6c  stur     q0, [x19, #4]
00019d70  add      x2, x2, #0xbc0
00019d74  stur     q0, [x19, #0x14]
00019d78  ldr      x19, [sp, #0x10]
00019d7c  add      x3, x3, #0xf3c
00019d80  ldp      x29, x30, [sp], #0x20
00019d84  b        #0x1dac0
00019d88  mov      w0, #0x12
00019d8c  bl       #0x1dfe0
00019d90  sub      sp, sp, #0x1d0
00019d94  stp      d15, d14, [sp, #0x130]
00019d98  stp      d13, d12, [sp, #0x140]
00019d9c  stp      d11, d10, [sp, #0x150]
00019da0  stp      d9, d8, [sp, #0x160]
00019da4  stp      x29, x30, [sp, #0x170]
00019da8  add      x29, sp, #0x170
00019dac  stp      x28, x27, [sp, #0x180]
00019db0  stp      x26, x25, [sp, #0x190]
00019db4  stp      x24, x23, [sp, #0x1a0]
00019db8  stp      x22, x21, [sp, #0x1b0]
00019dbc  stp      x20, x19, [sp, #0x1c0]
00019dc0  mrs      x14, tpidr_el0
00019dc4  add      w9, w3, #7
00019dc8  cmp      w3, #0
00019dcc  mov      x20, x0
00019dd0  ldr      x10, [x14, #0x28]
00019dd4  csel     w8, w9, w3, lt
00019dd8  mov      w11, #-0xffffffff80000000
00019ddc  cmp      w2, w11
00019de0  stur     x10, [x29, #-0x50]
00019de4  b.ne     #0x19df0
00019de8  cmn      w9, #8
00019dec  b.hs     #0x1a968
00019df0  asr      w9, w8, #3
00019df4  sdiv     w8, w2, w9
00019df8  cmp      w8, #0
00019dfc  cinc     w10, w8, lt
00019e00  cmp      w5, #2
00019e04  asr      w24, w10, #1
00019e08  mov      w10, #2
00019e0c  csel     w26, w6, w10, lt
00019e10  lsl      x10, x24, #5
00019e14  tst      x10, #-0x100000000
00019e18  stur     x10, [x29, #-0x88]
00019e1c  b.ne     #0x1a960
00019e20  adrp     x25, #0x1f000
00019e24  ldr      x25, [x25, #0x410]
00019e28  add      x11, x25, #0x10, lsl #12
00019e2c  add      x10, x25, #0x3a0
00019e30  add      x11, x11, #0x3a0
00019e34  add      x12, x25, #0x120, lsl #12
00019e38  add      x13, x25, #0x130, lsl #12
00019e3c  add      x12, x12, #0x3a0
00019e40  add      x13, x13, #0x3a0
00019e44  stp      x10, x11, [x29, #-0x60]
00019e48  add      w10, w8, #1
00019e4c  cmp      w10, #3
00019e50  stp      x12, x13, [x29, #-0x70]
00019e54  b.hs     #0x19e60
00019e58  mov      w0, #-6
00019e5c  b        #0x1a814
00019e60  mov      w12, #0x10
00019e64  add      x10, x25, #0x10
00019e68  add      x11, x25, #0x50
00019e6c  subs     w19, w12, w7
00019e70  stp      x10, x11, [x29, #-0x80]
00019e74  b.vs     #0x1a964
00019e78  cmp      w2, #1
00019e7c  b.lt     #0x19ea0
00019e80  sdiv     w9, w3, w9
00019e84  adds     w9, w9, w9
00019e88  b.vs     #0x1a960
00019e8c  sdiv     w10, w2, w9
00019e90  msub     w9, w10, w9, w2
00019e94  cbz      w9, #0x19ea8
00019e98  mov      w0, #-3
00019e9c  b        #0x1a814
00019ea0  mov      w0, #-2
00019ea4  b        #0x1a814
00019ea8  cmp      w3, #0x10
00019eac  stp      x1, x24, [sp, #8]
00019eb0  str      x14, [sp]
00019eb4  b.eq     #0x19f28
00019eb8  cmp      w3, #0x18
00019ebc  b.ne     #0x19f8c
00019ec0  cmp      w8, #2
00019ec4  b.lt     #0x1a028
00019ec8  add      x8, x25, #0x10, lsl #12
00019ecc  mov      x9, #-0x10000
00019ed0  add      x8, x8, #0x3a0
00019ed4  mov      x10, x24
00019ed8  ldrb     w11, [x20]
00019edc  subs     x10, x10, #1
00019ee0  ldrb     w12, [x20, #1]
00019ee4  ldrb     w13, [x20, #2]
00019ee8  lsl      w11, w11, #8
00019eec  bfi      w11, w12, #0x10, #8
00019ef0  bfi      w11, w13, #0x18, #8
00019ef4  scvtf    d0, w11
00019ef8  str      d0, [x8, x9]
00019efc  ldrb     w11, [x20, #3]
00019f00  ldrb     w12, [x20, #4]
00019f04  ldrb     w13, [x20, #5]
00019f08  add      x20, x20, #6
00019f0c  lsl      w11, w11, #8
00019f10  bfi      w11, w12, #0x10, #8
00019f14  bfi      w11, w13, #0x18, #8
00019f18  scvtf    d0, w11
00019f1c  str      d0, [x8], #8
00019f20  b.ne     #0x19ed8
00019f24  b        #0x1a028
00019f28  cmp      w8, #2
00019f2c  b.lt     #0x1a028
00019f30  adrp     x8, #0x8000
00019f34  add      x9, x25, #0x10, lsl #12
00019f38  add      x21, x9, #0x3a0
00019f3c  mov      x22, #-0x10000
00019f40  mov      x23, x24
00019f44  ldr      q0, [x8, #0xf0]
00019f48  stur     q0, [x29, #-0xa0]
00019f4c  ldrsh    w0, [x20]
00019f50  bl       #0x1d358
00019f54  ldur     q1, [x29, #-0xa0]
00019f58  bl       #0x1d3c4
00019f5c  bl       #0x1d888
00019f60  str      d0, [x21, x22]
00019f64  ldrsh    w0, [x20, #2]
00019f68  bl       #0x1d358
00019f6c  ldur     q1, [x29, #-0xa0]
00019f70  bl       #0x1d3c4
00019f74  bl       #0x1d888
00019f78  subs     x23, x23, #1
00019f7c  add      x20, x20, #4
00019f80  str      d0, [x21], #8
00019f84  b.ne     #0x19f4c
00019f88  b        #0x1a028
00019f8c  cmp      w8, #2
00019f90  b.lt     #0x1a028
00019f94  mov      w23, #0x3a0
00019f98  adrp     x11, #0x8000
00019f9c  movk     w23, #1, lsl #16
00019fa0  cmp      w24, #2
00019fa4  b.lo     #0x19fcc
00019fa8  lsl      x8, x24, #3
00019fac  add      x10, x25, #0x3a0
00019fb0  add      x9, x20, x8
00019fb4  cmp      x9, x10
00019fb8  b.ls     #0x1a86c
00019fbc  add      x8, x8, x23
00019fc0  add      x8, x25, x8
00019fc4  cmp      x8, x20
00019fc8  b.ls     #0x1a86c
00019fcc  mov      x22, xzr
00019fd0  mov      x21, x20
00019fd4  add      x8, x23, x22, lsl #3
00019fd8  sub      x20, x24, x22
00019fdc  add      x22, x25, x8
00019fe0  ldr      q0, [x11, #0xc0]
00019fe4  mov      x23, #-0x10000
00019fe8  stur     q0, [x29, #-0xa0]
00019fec  ldr      w0, [x21]
00019ff0  bl       #0x1d358
00019ff4  ldur     q1, [x29, #-0xa0]
00019ff8  bl       #0x1d3c4
00019ffc  bl       #0x1d888
0001a000  str      d0, [x22, x23]
0001a004  ldr      w0, [x21, #4]
0001a008  bl       #0x1d358
0001a00c  ldur     q1, [x29, #-0xa0]
0001a010  bl       #0x1d3c4
0001a014  bl       #0x1d888
0001a018  subs     x20, x20, #1
0001a01c  add      x21, x21, #8
0001a020  str      d0, [x22], #8
0001a024  b.ne     #0x19fec
0001a028  ucvtf    d0, w24
0001a02c  lsl      w8, w24, #1
0001a030  lsl      w9, w24, #2
0001a034  mov      w23, #0x3a0
0001a038  movk     w23, #0xa, lsl #16
0001a03c  lsl      w10, w24, #3
0001a040  lsl      x11, x24, #3
0001a044  scvtf    d8, w19
0001a048  str      d0, [sp, #0xb0]
0001a04c  ucvtf    d0, w8
0001a050  ldur     x8, [x29, #-0x88]
0001a054  ucvtf    d1, w9
0001a058  add      x9, x25, x23
0001a05c  stur     x11, [x29, #-0xa0]
0001a060  lsl      w11, w24, #4
0001a064  mov      w24, #0x3a0
0001a068  mov      w8, w8
0001a06c  str      d0, [sp, #0xa0]
0001a070  str      x9, [sp, #0x78]
0001a074  adrp     x9, #0x7000
0001a078  ucvtf    d0, w10
0001a07c  adrp     x10, #0x7000
0001a080  str      x8, [sp, #0x18]
0001a084  adrp     x8, #0x7000
0001a088  ldr      d15, [x9, #0xee8]
0001a08c  adrp     x9, #0x7000
0001a090  ldr      d9, [x10, #0xe90]
0001a094  adrp     x10, #0x7000
0001a098  ldr      d14, [x8, #0xee0]
0001a09c  adrp     x8, #0x7000
0001a0a0  ldr      d11, [x9, #0xf30]
0001a0a4  adrp     x9, #0x7000
0001a0a8  ldr      d12, [x10, #0xfe0]
0001a0ac  adrp     x10, #0x7000
0001a0b0  ldr      d10, [x8, #0xeb8]
0001a0b4  adrp     x8, #0x7000
0001a0b8  ldr      d16, [x9, #0xed0]
0001a0bc  adrp     x9, #0x7000
0001a0c0  ldr      d18, [x10, #0xfc0]
0001a0c4  adrp     x10, #0x7000
0001a0c8  ldr      d13, [x8, #0xf70]
0001a0cc  adrp     x8, #0x7000
0001a0d0  ldr      d19, [x9, #0xe60]
0001a0d4  adrp     x9, #0x7000
0001a0d8  ldr      d21, [x10, #0xfc8]
0001a0dc  adrp     x10, #0x7000
0001a0e0  ldr      d17, [x8, #0xea8]
0001a0e4  adrp     x8, #0x7000
0001a0e8  ldr      d22, [x9, #0xeb0]
0001a0ec  adrp     x9, #0x7000
0001a0f0  stp      d0, d1, [sp, #0x88]
0001a0f4  ucvtf    d0, w11
0001a0f8  ldr      d20, [x8, #0xe88]
0001a0fc  adrp     x8, #0x7000
0001a100  movk     w24, #0x14, lsl #16
0001a104  mov      x28, xzr
0001a108  add      x22, x25, x24
0001a10c  mov      w27, #0x7fffffff
0001a110  ldr      d23, [x8, #0xe78]
0001a114  adrp     x8, #0x7000
0001a118  mov      w19, #0x30
0001a11c  sub      x20, x29, #0x80
0001a120  ldr      d25, [x10, #0xf48]
0001a124  str      d0, [sp, #0x80]
0001a128  ldr      d27, [x9, #0xf50]
0001a12c  stp      d17, d16, [sp, #0x68]
0001a130  ldr      d28, [x8, #0xf78]
0001a134  stp      d19, d18, [sp, #0x58]
0001a138  stp      d21, d20, [sp, #0x48]
0001a13c  stp      d23, d22, [sp, #0x38]
0001a140  stp      d27, d25, [sp, #0x28]
0001a144  str      d28, [sp, #0x20]
0001a148  b        #0x1a158
0001a14c  add      x28, x28, #1
0001a150  cmp      x28, #2
0001a154  b.eq     #0x1a5a4
0001a158  ldr      d0, [sp, #0xb0]
0001a15c  lsl      x8, x28, #3
0001a160  sub      x9, x29, #0x70
0001a164  ldr      x0, [sp, #0x78]
0001a168  ldur     x2, [x29, #-0xa0]
0001a16c  str      d0, [x22]
0001a170  ldr      d0, [sp, #0xa0]
0001a174  ldr      x21, [x9, x8]
0001a178  sub      x9, x29, #0x60
0001a17c  str      d0, [x22, #8]
0001a180  ldr      d0, [sp, #0x90]
0001a184  ldr      x1, [x9, x8]
0001a188  str      d0, [x22, #0x10]
0001a18c  ldr      d0, [sp, #0x88]
0001a190  str      d0, [x22, #0x18]
0001a194  ldr      d0, [sp, #0x80]
0001a198  str      d0, [x22, #0x20]
0001a19c  bl       #0x1e040
0001a1a0  mov      x8, xzr
0001a1a4  b        #0x1a1b4
0001a1a8  add      x8, x8, #1
0001a1ac  cmp      x8, #5
0001a1b0  b.eq     #0x1a314
0001a1b4  add      x9, x25, x8, lsl #3
0001a1b8  add      x9, x9, x24
0001a1bc  ldr      d0, [x9]
0001a1c0  fcmp     d0, #0.0
0001a1c4  b.le     #0x1a204
0001a1c8  add      x11, x25, #0x20, lsl #12
0001a1cc  mov      x10, xzr
0001a1d0  add      x11, x11, #0x3a8
0001a1d4  add      x12, x25, x10, lsl #3
0001a1d8  cmp      x10, x27
0001a1dc  ldr      d0, [x12, x23]
0001a1e0  str      xzr, [x11]
0001a1e4  stur     d0, [x11, #-8]
0001a1e8  b.eq     #0x1a95c
0001a1ec  add      x10, x10, #1
0001a1f0  ldr      d0, [x9]
0001a1f4  add      x11, x11, #0x10
0001a1f8  ucvtf    d1, w10
0001a1fc  fcmp     d0, d1
0001a200  b.gt     #0x1a1d4
0001a204  fadd     d0, d0, d0
0001a208  fcmp     d0, #0.0
0001a20c  b.le     #0x1a1a8
0001a210  madd     x3, x8, x19, x25
0001a214  add      x4, x25, x23
0001a218  mov      w5, #1
0001a21c  mov      w6, #-1
0001a220  add      x10, x3, #0x218
0001a224  add      x11, x3, #0x210
0001a228  add      x12, x3, #0x220
0001a22c  add      x13, x3, #0x230
0001a230  add      x14, x3, #0x228
0001a234  add      x15, x3, #0x238
0001a238  add      x16, x3, #0x98
0001a23c  add      x17, x3, #0x90
0001a240  add      x0, x3, #0xa0
0001a244  add      x1, x3, #0xb0
0001a248  add      x2, x3, #0xa8
0001a24c  add      x3, x3, #0xb8
0001a250  sub      x7, x4, #0x80, lsl #12
0001a254  ldr      d0, [x7]
0001a258  fmul     d0, d0, d14
0001a25c  cbz      x28, #0x1a2a0
0001a260  ldr      d1, [x10]
0001a264  ldr      d2, [x15]
0001a268  ldr      d4, [x13]
0001a26c  fmadd    d0, d1, d15, d0
0001a270  str      d1, [x12]
0001a274  fmul     d3, d2, d9
0001a278  str      d4, [x15]
0001a27c  fadd     d5, d1, d0
0001a280  str      d0, [x11]
0001a284  fmadd    d3, d4, d10, d3
0001a288  str      d0, [x10]
0001a28c  fmadd    d3, d5, d11, d3
0001a290  fmul     d5, d3, d12
0001a294  str      d3, [x14]
0001a298  str      d3, [x13]
0001a29c  b        #0x1a2dc
0001a2a0  ldr      d1, [x16]
0001a2a4  ldr      d2, [x3]
0001a2a8  ldr      d4, [x1]
0001a2ac  fmadd    d0, d1, d15, d0
0001a2b0  str      d1, [x0]
0001a2b4  fmul     d3, d2, d9
0001a2b8  str      d4, [x3]
0001a2bc  fadd     d5, d1, d0
0001a2c0  str      d0, [x17]
0001a2c4  fmadd    d3, d4, d10, d3
0001a2c8  str      d0, [x16]
0001a2cc  fmadd    d3, d5, d11, d3
0001a2d0  fmul     d5, d3, d12
0001a2d4  str      d3, [x2]
0001a2d8  str      d3, [x1]
0001a2dc  fmadd    d5, d4, d13, d5
0001a2e0  fmadd    d0, d2, d12, d5
0001a2e4  str      d0, [x7]
0001a2e8  str      d0, [x4]
0001a2ec  cbz      x6, #0x1a95c
0001a2f0  ldr      d0, [x9]
0001a2f4  ucvtf    d1, w5
0001a2f8  add      w5, w5, #1
0001a2fc  sub      x6, x6, #1
0001a300  add      x4, x4, #8
0001a304  fadd     d0, d0, d0
0001a308  fcmp     d0, d1
0001a30c  b.gt     #0x1a250
0001a310  b        #0x1a1a8
0001a314  ldp      d17, d16, [sp, #0x68]
0001a318  fmov     d24, #-1.00000000
0001a31c  fmov     d26, #1.00000000
0001a320  ldp      d19, d18, [sp, #0x58]
0001a324  adrp     x12, #0x8000
0001a328  adrp     x13, #0x7000
0001a32c  ldp      d21, d20, [sp, #0x48]
0001a330  adrp     x14, #0x7000
0001a334  adrp     x15, #0x7000
0001a338  ldp      d23, d22, [sp, #0x38]
0001a33c  adrp     x16, #0x7000
0001a340  adrp     x17, #0x8000
0001a344  ldp      d27, d25, [sp, #0x28]
0001a348  adrp     x0, #0x7000
0001a34c  adrp     x1, #0x7000
0001a350  ldur     x8, [x29, #-0x88]
0001a354  adrp     x2, #0x7000
0001a358  ldr      d28, [sp, #0x20]
0001a35c  adrp     x3, #0x7000
0001a360  adrp     x4, #0x7000
0001a364  adrp     x5, #0x7000
0001a368  adrp     x6, #0x7000
0001a36c  adrp     x7, #0x7000
0001a370  adrp     x30, #0x7000
0001a374  cbz      w8, #0x1a14c
0001a378  add      x8, x25, #0x20, lsl #12
0001a37c  ldr      x9, [sp, #0x18]
0001a380  add      x8, x8, #0x3a0
0001a384  b        #0x1a434
0001a388  ldr      x10, [x20, x28, lsl #3]
0001a38c  ldr      d4, [x15, #0xe50]
0001a390  ldr      d6, [x12, #0x10]
0001a394  ldr      d7, [x13, #0xf58]
0001a398  ldp      d0, d1, [x10]
0001a39c  ldp      d3, d5, [x10, #0x10]
0001a3a0  fmul     d2, d0, d25
0001a3a4  fmul     d0, d0, d4
0001a3a8  ldr      d4, [x16, #0xff8]
0001a3ac  fmadd    d2, d1, d27, d2
0001a3b0  fmadd    d0, d1, d4, d0
0001a3b4  ldr      d4, [x17, #0x18]
0001a3b8  fmadd    d2, d3, d28, d2
0001a3bc  fmadd    d0, d3, d4, d0
0001a3c0  ldr      d4, [x14, #0xec0]
0001a3c4  ldr      d3, [x0, #0xfb8]
0001a3c8  fmadd    d2, d5, d6, d2
0001a3cc  ldp      d1, d6, [x10, #0x20]
0001a3d0  fmadd    d0, d5, d3, d0
0001a3d4  ldr      d3, [x1, #0xe58]
0001a3d8  fmadd    d2, d1, d7, d2
0001a3dc  ldr      d7, [x8]
0001a3e0  fmadd    d0, d1, d3, d0
0001a3e4  ldr      d1, [x2, #0xe80]
0001a3e8  fmadd    d2, d7, d8, d2
0001a3ec  fmadd    d0, d6, d1, d0
0001a3f0  fmadd    d2, d6, d4, d2
0001a3f4  fcmp     d2, #0.0
0001a3f8  fadd     d0, d0, d2
0001a3fc  cset     w11, ge
0001a400  fcsel    d1, d26, d24, lt
0001a404  strb     w11, [x21]
0001a408  ldp      q4, q3, [x10]
0001a40c  fadd     d0, d0, d1
0001a410  stur     q4, [x10, #8]
0001a414  ldr      d2, [x10, #0x20]
0001a418  stur     q3, [x10, #0x18]
0001a41c  str      d2, [x10, #0x28]
0001a420  str      d0, [x10]
0001a424  add      x8, x8, #8
0001a428  add      x21, x21, #1
0001a42c  subs     x9, x9, #1
0001a430  b.eq     #0x1a14c
0001a434  cmp      w26, #2
0001a438  b.eq     #0x1a544
0001a43c  cmp      w26, #1
0001a440  b.eq     #0x1a388
0001a444  cbnz     w26, #0x1a424
0001a448  ldr      x10, [x20, x28, lsl #3]
0001a44c  adrp     x11, #0x7000
0001a450  ldr      d0, [x3, #0xe98]
0001a454  ldr      d3, [x4, #0xf60]
0001a458  ldr      d4, [x5, #0xf98]
0001a45c  ldp      d1, d2, [x10]
0001a460  ldr      d5, [x11, #0xed8]
0001a464  adrp     x11, #0x7000
0001a468  ldr      d7, [x7, #0xf38]
0001a46c  fmul     d0, d1, d0
0001a470  fmul     d1, d1, d5
0001a474  ldr      d5, [x11, #0xe68]
0001a478  adrp     x11, #0x7000
0001a47c  fmadd    d0, d2, d3, d0
0001a480  ldp      d3, d6, [x10, #0x10]
0001a484  fmadd    d1, d2, d5, d1
0001a488  ldr      d2, [x11, #0xef8]
0001a48c  adrp     x11, #0x7000
0001a490  fmadd    d0, d3, d4, d0
0001a494  ldr      d4, [x6, #0xfa8]
0001a498  fmadd    d1, d3, d2, d1
0001a49c  ldr      d2, [x11, #0xec8]
0001a4a0  adrp     x11, #0x7000
0001a4a4  fmadd    d0, d6, d4, d0
0001a4a8  ldp      d4, d5, [x10, #0x20]
0001a4ac  fmadd    d1, d6, d2, d1
0001a4b0  ldr      d3, [x11, #0xfe8]
0001a4b4  adrp     x11, #0x8000
0001a4b8  fmadd    d0, d4, d7, d0
0001a4bc  ldr      d7, [x30, #0xef0]
0001a4c0  ldr      d2, [x11]
0001a4c4  adrp     x11, #0x7000
0001a4c8  fmadd    d0, d5, d7, d0
0001a4cc  fmadd    d1, d4, d2, d1
0001a4d0  ldp      d7, d6, [x10, #0x30]
0001a4d4  ldr      d2, [x11, #0xf18]
0001a4d8  adrp     x11, #0x7000
0001a4dc  fmadd    d0, d7, d3, d0
0001a4e0  ldr      d3, [x8]
0001a4e4  fmadd    d1, d5, d2, d1
0001a4e8  fmadd    d0, d3, d8, d0
0001a4ec  ldr      d3, [x11, #0xfa0]
0001a4f0  adrp     x11, #0x7000
0001a4f4  fmadd    d0, d6, d3, d0
0001a4f8  ldr      d2, [x11, #0xf80]
0001a4fc  adrp     x11, #0x8000
0001a500  fmadd    d1, d7, d2, d1
0001a504  fcmp     d0, #0.0
0001a508  ldr      d2, [x11, #8]
0001a50c  cset     w11, ge
0001a510  fmadd    d1, d6, d2, d1
0001a514  strb     w11, [x21]
0001a518  ldp      q4, q3, [x10, #0x10]
0001a51c  fadd     d0, d1, d0
0001a520  fcsel    d1, d26, d24, lt
0001a524  stur     q4, [x10, #0x18]
0001a528  fadd     d0, d0, d1
0001a52c  ldr      d2, [x10, #0x30]
0001a530  stur     q3, [x10, #0x28]
0001a534  ldr      q5, [x10]
0001a538  str      d2, [x10, #0x38]
0001a53c  stur     q5, [x10, #8]
0001a540  b        #0x1a420
0001a544  ldr      x10, [x20, x28, lsl #3]
0001a548  ldr      d5, [x8]
0001a54c  ldp      d0, d1, [x10]
0001a550  ldp      d3, d4, [x10, #0x10]
0001a554  fmul     d2, d0, d16
0001a558  fmul     d0, d0, d20
0001a55c  fmadd    d2, d1, d17, d2
0001a560  fmadd    d0, d1, d21, d0
0001a564  fmadd    d2, d3, d18, d2
0001a568  fmadd    d0, d3, d22, d0
0001a56c  fmadd    d1, d5, d8, d2
0001a570  fmadd    d0, d4, d23, d0
0001a574  fmadd    d1, d4, d19, d1
0001a578  fcmp     d1, #0.0
0001a57c  fadd     d0, d0, d1
0001a580  fcsel    d1, d26, d24, lt
0001a584  cset     w11, ge
0001a588  strb     w11, [x21]
0001a58c  fadd     d0, d0, d1
0001a590  ldr      d2, [x10, #0x10]
0001a594  ldr      q3, [x10]
0001a598  str      d2, [x10, #0x18]
0001a59c  stur     q3, [x10, #8]
0001a5a0  b        #0x1a420
0001a5a4  ldp      x13, x3, [sp, #8]
0001a5a8  ldur     x8, [x29, #-0x88]
0001a5ac  ldr      x4, [sp, #0x18]
0001a5b0  cbz      w8, #0x1a7e4
0001a5b4  add      x8, x4, #0x130, lsl #12
0001a5b8  add      x8, x8, #0x3a7
0001a5bc  and      x9, x8, #0x1ffffffe0
0001a5c0  sub      x8, x4, #1
0001a5c4  add      x9, x25, x9
0001a5c8  cmp      x9, x13
0001a5cc  b.ls     #0x1a6cc
0001a5d0  lsr      x9, x8, #2
0001a5d4  add      x10, x25, #0x120, lsl #12
0001a5d8  and      x9, x9, #0x3ffffffffffffffe
0001a5dc  add      x10, x10, #0x3a0
0001a5e0  add      x9, x9, x13
0001a5e4  add      x9, x9, #2
0001a5e8  cmp      x9, x10
0001a5ec  b.ls     #0x1a6cc
0001a5f0  add      x9, x25, #0x120, lsl #12
0001a5f4  mov      x8, xzr
0001a5f8  add      x12, x9, #0x3a0
0001a5fc  add      x9, x13, #1
0001a600  mov      w10, #0x10000
0001a604  mov      x11, x12
0001a608  ldr      x13, [x11], #8
0001a60c  ldr      x12, [x12, x10]
0001a610  add      x8, x8, #8
0001a614  cmp      x8, x4
0001a618  lsr      x14, x13, #0x38
0001a61c  lsr      x15, x13, #2
0001a620  ubfx     x16, x13, #0xb, #0x15
0001a624  and      w15, w15, #0xffffffc0
0001a628  orr      w14, w14, w13, lsl #7
0001a62c  ubfx     x17, x13, #0x14, #0xc
0001a630  and      w16, w16, #0xe0
0001a634  orr      w14, w14, w15
0001a638  and      w17, w17, #0xf0
0001a63c  lsr      x1, x13, #0x1d
0001a640  orr      w14, w14, w16
0001a644  and      w1, w1, #0xf8
0001a648  lsr      x2, x13, #0x26
0001a64c  orr      w14, w14, w17
0001a650  and      w15, w2, #0xfc
0001a654  lsr      x13, x13, #0x2f
0001a658  orr      w14, w14, w1
0001a65c  lsr      x0, x12, #0x38
0001a660  and      w13, w13, #0xfe
0001a664  orr      w14, w14, w15
0001a668  lsr      x15, x12, #2
0001a66c  orr      w13, w14, w13
0001a670  and      w14, w15, #0xffffffc0
0001a674  ubfx     x15, x12, #0xb, #0x15
0001a678  orr      w0, w0, w12, lsl #7
0001a67c  ubfx     x16, x12, #0x14, #0xc
0001a680  and      w15, w15, #0xe0
0001a684  orr      w14, w0, w14
0001a688  and      w16, w16, #0xf0
0001a68c  lsr      x17, x12, #0x1d
0001a690  orr      w14, w14, w15
0001a694  and      w17, w17, #0xf8
0001a698  lsr      x0, x12, #0x26
0001a69c  orr      w14, w14, w16
0001a6a0  and      w15, w0, #0xfc
0001a6a4  lsr      x12, x12, #0x2f
0001a6a8  orr      w14, w14, w17
0001a6ac  and      w12, w12, #0xfe
0001a6b0  orr      w14, w14, w15
0001a6b4  sturb    w13, [x9, #-1]
0001a6b8  orr      w12, w14, w12
0001a6bc  strb     w12, [x9], #2
0001a6c0  mov      x12, x11
0001a6c4  b.lo     #0x1a608
0001a6c8  b        #0x1a7e4
0001a6cc  add      x9, x25, #0x120, lsl #12
0001a6d0  lsr      x8, x8, #3
0001a6d4  add      x11, x9, #0x3a0
0001a6d8  movi     v0.2s, #0xc0
0001a6dc  movi     v1.2s, #0xe0
0001a6e0  movi     v2.2s, #0xf0
0001a6e4  movi     v3.2s, #0xf8
0001a6e8  movi     v4.2s, #0xfc
0001a6ec  movi     v5.2s, #0xfe
0001a6f0  add      x8, x8, #1
0001a6f4  mov      w9, #0x10000
0001a6f8  mov      x10, x11
0001a6fc  ldr      q7, [x11, x9]
0001a700  subs     x8, x8, #2
0001a704  ldr      q6, [x10], #0x10
0001a708  mov      x11, x10
0001a70c  ushr     v16.2d, v6.2d, #0x38
0001a710  xtn      v17.2s, v6.2d
0001a714  ushr     v20.2d, v7.2d, #0x38
0001a718  xtn      v21.2s, v7.2d
0001a71c  shl      v22.2s, v17.2s, #7
0001a720  ushr     v23.2s, v17.2s, #2
0001a724  shl      v24.2s, v21.2s, #7
0001a728  ushr     v25.2s, v21.2s, #2
0001a72c  xtn      v16.2s, v16.2d
0001a730  xtn      v20.2s, v20.2d
0001a734  ushr     v18.2d, v6.2d, #0x26
0001a738  and      v23.8b, v23.8b, v0.8b
0001a73c  orr      v16.8b, v22.8b, v16.8b
0001a740  ushr     v22.2s, v17.2s, #0xb
0001a744  orr      v20.8b, v24.8b, v20.8b
0001a748  ushr     v24.2s, v21.2s, #0xb
0001a74c  and      v25.8b, v25.8b, v0.8b
0001a750  ushr     v17.2s, v17.2s, #0x14
0001a754  ushr     v21.2s, v21.2s, #0x14
0001a758  xtn      v18.2s, v18.2d
0001a75c  orr      v16.8b, v16.8b, v23.8b
0001a760  and      v22.8b, v22.8b, v1.8b
0001a764  and      v23.8b, v24.8b, v1.8b
0001a768  and      v18.8b, v18.8b, v4.8b
0001a76c  orr      v20.8b, v20.8b, v25.8b
0001a770  and      v17.8b, v17.8b, v2.8b
0001a774  ushr     v19.2d, v6.2d, #0x2f
0001a778  shrn     v6.2s, v6.2d, #0x1d
0001a77c  orr      v16.8b, v16.8b, v22.8b
0001a780  and      v21.8b, v21.8b, v2.8b
0001a784  shrn     v22.2s, v7.2d, #0x1d
0001a788  orr      v20.8b, v20.8b, v23.8b
0001a78c  ushr     v23.2d, v7.2d, #0x26
0001a790  and      v6.8b, v6.8b, v3.8b
0001a794  orr      v16.8b, v16.8b, v17.8b
0001a798  and      v17.8b, v22.8b, v3.8b
0001a79c  xtn      v19.2s, v19.2d
0001a7a0  orr      v20.8b, v20.8b, v21.8b
0001a7a4  ushr     v7.2d, v7.2d, #0x2f
0001a7a8  xtn      v21.2s, v23.2d
0001a7ac  orr      v6.8b, v16.8b, v6.8b
0001a7b0  and      v16.8b, v21.8b, v4.8b
0001a7b4  and      v19.8b, v19.8b, v5.8b
0001a7b8  orr      v17.8b, v20.8b, v17.8b
0001a7bc  xtn      v7.2s, v7.2d
0001a7c0  orr      v6.8b, v6.8b, v18.8b
0001a7c4  and      v7.8b, v7.8b, v5.8b
0001a7c8  orr      v16.8b, v17.8b, v16.8b
0001a7cc  orr      v6.8b, v6.8b, v19.8b
0001a7d0  orr      v7.8b, v16.8b, v7.8b
0001a7d4  trn1     v6.8h, v6.8h, v7.8h
0001a7d8  xtn      v6.8b, v6.8h
0001a7dc  st1      {v6.s}[0], [x13], #4
0001a7e0  b.ne     #0x1a6fc
0001a7e4  mov      w8, #-0x4000000
0001a7e8  add      w8, w3, w8
0001a7ec  lsr      w8, w8, #0x1b
0001a7f0  cmp      w8, #0x1f
0001a7f4  b.lo     #0x1a960
0001a7f8  ldur     x9, [x29, #-0x88]
0001a7fc  ldr      x14, [sp]
0001a800  add      w8, w9, #7
0001a804  cmp      w9, #0
0001a808  csel     w8, w8, w9, lt
0001a80c  asr      w8, w8, #3
0001a810  lsl      w0, w8, #1
0001a814  adrp     x8, #0x20000
0001a818  ldr      w9, [x8, #0xcf0]
0001a81c  cbz      w9, #0x1a82c
0001a820  subs     w9, w9, #1
0001a824  b.vs     #0x1a964
0001a828  str      w9, [x8, #0xcf0]
0001a82c  ldr      x8, [x14, #0x28]
0001a830  ldur     x9, [x29, #-0x50]
0001a834  cmp      x8, x9
0001a838  b.ne     #0x1a96c
0001a83c  ldp      x20, x19, [sp, #0x1c0]
0001a840  ldp      x22, x21, [sp, #0x1b0]
0001a844  ldp      x24, x23, [sp, #0x1a0]
0001a848  ldp      x26, x25, [sp, #0x190]
0001a84c  ldp      x28, x27, [sp, #0x180]
0001a850  ldp      x29, x30, [sp, #0x170]
0001a854  ldp      d9, d8, [sp, #0x160]
0001a858  ldp      d11, d10, [sp, #0x150]
0001a85c  ldp      d13, d12, [sp, #0x140]
0001a860  ldp      d15, d14, [sp, #0x130]
0001a864  add      sp, sp, #0x1d0
0001a868  ret      
0001a86c  and      x22, x24, #0xfffffffe
0001a870  add      x8, x25, #0x10, lsl #12
0001a874  add      x27, x8, #0x3a0
0001a878  ldr      q0, [x11, #0xc0]
0001a87c  add      x21, x20, x22, lsl #3
0001a880  mov      x28, #-0x10000
0001a884  mov      x24, x22
0001a888  stur     q0, [x29, #-0xa0]
0001a88c  ld2      {v0.2s, v1.2s}, [x20], #16
0001a890  mov      w0, v0.s[1]
0001a894  add      x8, sp, #0xb0
0001a898  st1      {v0.2d, v1.2d}, [x8]
0001a89c  bl       #0x1d358
0001a8a0  add      x8, sp, #0xb0
0001a8a4  str      q0, [sp, #0xa0]
0001a8a8  ld1      {v0.2d, v1.2d}, [x8]
0001a8ac  fmov     w0, s0
0001a8b0  bl       #0x1d358
0001a8b4  ldur     q1, [x29, #-0xa0]
0001a8b8  bl       #0x1d3c4
0001a8bc  str      q0, [sp, #0x90]
0001a8c0  ldr      q0, [sp, #0xa0]
0001a8c4  ldur     q1, [x29, #-0xa0]
0001a8c8  bl       #0x1d3c4
0001a8cc  bl       #0x1d888
0001a8d0  str      q0, [sp, #0xa0]
0001a8d4  ldr      q0, [sp, #0x90]
0001a8d8  bl       #0x1d888
0001a8dc  add      x8, sp, #0xb0
0001a8e0  ld1      {v1.2d, v2.2d}, [x8]
0001a8e4  mov      w0, v2.s[1]
0001a8e8  ldr      q1, [sp, #0xa0]
0001a8ec  mov      v0.d[1], v1.d[0]
0001a8f0  str      q0, [x27, x28]
0001a8f4  bl       #0x1d358
0001a8f8  add      x8, sp, #0xb0
0001a8fc  str      q0, [sp, #0xa0]
0001a900  ld1      {v0.2d, v1.2d}, [x8]
0001a904  fmov     w0, s1
0001a908  bl       #0x1d358
0001a90c  ldur     q1, [x29, #-0xa0]
0001a910  bl       #0x1d3c4
0001a914  str      q0, [sp, #0xb0]
0001a918  ldr      q0, [sp, #0xa0]
0001a91c  ldur     q1, [x29, #-0xa0]
0001a920  bl       #0x1d3c4
0001a924  bl       #0x1d888
0001a928  str      q0, [sp, #0xa0]
0001a92c  ldr      q0, [sp, #0xb0]
0001a930  bl       #0x1d888
0001a934  ldr      q1, [sp, #0xa0]
0001a938  subs     x24, x24, #2
0001a93c  mov      v0.d[1], v1.d[0]
0001a940  str      q0, [x27], #0x10
0001a944  b.ne     #0x1a88c
0001a948  ldr      x24, [sp, #0x10]
0001a94c  adrp     x11, #0x8000
0001a950  cmp      x22, x24
0001a954  b.ne     #0x19fd4
0001a958  b        #0x1a028
0001a95c  bl       #0x1daf0
0001a960  bl       #0x1db90
0001a964  bl       #0x1dba0
0001a968  bl       #0x1dea0
0001a96c  bl       #0x1e020
0001a970  adrp     x0, #0x1f000
0001a974  mov      w2, #0x3e0
0001a978  mov      w1, wzr
0001a97c  movk     w2, #0x14, lsl #16
0001a980  ldr      x0, [x0, #0x410]
0001a984  b        #0x1e060
0001a988  sub      sp, sp, #0x40
0001a98c  stp      x29, x30, [sp, #0x20]
0001a990  add      x29, sp, #0x20
0001a994  str      x19, [sp, #0x30]
0001a998  sub      w8, w0, #1
0001a99c  cmp      w8, #3
0001a9a0  b.hi     #0x1ab68
0001a9a4  adrp     x9, #0x8000
0001a9a8  mov      w19, w1
0001a9ac  add      x9, x9, #0x100
0001a9b0  adr      x10, #0x1a9c0
0001a9b4  ldrb     w11, [x9, x8]
0001a9b8  add      x10, x10, x11, lsl #2
0001a9bc  br       x10
0001a9c0  adrp     x8, #0x20000
0001a9c4  add      x0, sp, #0x10
0001a9c8  add      x1, sp, #8
0001a9cc  ldr      s0, [x8, #0xcf4]
0001a9d0  adrp     x8, #0x7000
0001a9d4  sshll    v0.2d, v0.2s, #0
0001a9d8  ldr      d1, [x8, #0xf28]
0001a9dc  scvtf    d0, d0
0001a9e0  fdiv     d0, d1, d0
0001a9e4  fcvt     s0, d0
0001a9e8  fcvt     d0, s0
0001a9ec  bl       #0x1e0b0
0001a9f0  adrp     x8, #0x7000
0001a9f4  fmov     d4, #1.00000000
0001a9f8  ldp      d3, d0, [sp, #8]
0001a9fc  adrp     x9, #0xedc000
0001aa00  adrp     x10, #0xedc000
0001aa04  ldr      d1, [x8, #0xfd0]
0001aa08  adrp     x8, #0xedc000
0001aa0c  fmul     d0, d0, d1
0001aa10  fmov     s1, #1.00000000
0001aa14  str      w19, [x8, #0x438]
0001aa18  adrp     x8, #0xedc000
0001aa1c  fcvt     s0, d0
0001aa20  fadd     s2, s0, s1
0001aa24  fdiv     s1, s1, s2
0001aa28  fsub     d2, d4, d3
0001aa2c  fmov     d4, #0.50000000
0001aa30  fadd     d3, d3, d3
0001aa34  fmul     d4, d2, d4
0001aa38  fcvt     s2, d2
0001aa3c  fcvt     s3, d3
0001aa40  fcvt     s4, d4
0001aa44  fmul     s4, s4, s1
0001aa48  fmul     s2, s2, s1
0001aa4c  fmul     s3, s3, s1
0001aa50  fnmsub   s0, s0, s1, s1
0001aa54  str      s4, [x9, #0x43c]
0001aa58  adrp     x9, #0xedc000
0001aa5c  str      s2, [x8, #0x440]
0001aa60  adrp     x8, #0xedc000
0001aa64  str      s4, [x10, #0x444]
0001aa68  str      s3, [x9, #0x448]
0001aa6c  str      s0, [x8, #0x44c]
0001aa70  b        #0x1ab68
0001aa74  adrp     x8, #0x20000
0001aa78  add      x0, x29, #0x18
0001aa7c  sub      x1, x29, #8
0001aa80  ldr      s0, [x8, #0xcf4]
0001aa84  adrp     x8, #0x7000
0001aa88  sshll    v0.2d, v0.2s, #0
0001aa8c  ldr      d1, [x8, #0xf00]
0001aa90  scvtf    d0, d0
0001aa94  fdiv     d0, d1, d0
0001aa98  fcvt     s0, d0
0001aa9c  fcvt     d0, s0
0001aaa0  bl       #0x1e0b0
0001aaa4  adrp     x8, #0x7000
0001aaa8  ldr      d0, [x29, #0x18]
0001aaac  ldur     d3, [x29, #-8]
0001aab0  fmov     d4, #1.00000000
0001aab4  adrp     x9, #0xedc000
0001aab8  adrp     x10, #0xedc000
0001aabc  ldr      d1, [x8, #0xf40]
0001aac0  adrp     x8, #0xedc000
0001aac4  fmul     d0, d0, d1
0001aac8  fmov     s1, #1.00000000
0001aacc  str      w19, [x8, #0x450]
0001aad0  adrp     x8, #0xedc000
0001aad4  fcvt     s0, d0
0001aad8  fadd     s2, s0, s1
0001aadc  fdiv     s1, s1, s2
0001aae0  fadd     d2, d3, d4
0001aae4  fmov     d4, #0.50000000
0001aae8  fadd     d3, d3, d3
0001aaec  fmul     d4, d2, d4
0001aaf0  fcvt     s2, d2
0001aaf4  fcvt     s3, d3
0001aaf8  fcvt     s4, d4
0001aafc  fneg     s2, s2
0001ab00  fmul     s4, s4, s1
0001ab04  fmul     s2, s2, s1
0001ab08  fmul     s3, s3, s1
0001ab0c  fnmsub   s0, s0, s1, s1
0001ab10  str      s4, [x9, #0x454]
0001ab14  adrp     x9, #0xedc000
0001ab18  str      s2, [x8, #0x458]
0001ab1c  adrp     x8, #0xedc000
0001ab20  str      s4, [x10, #0x45c]
0001ab24  str      s3, [x9, #0x460]
0001ab28  str      s0, [x8, #0x464]
0001ab2c  b        #0x1ab68
0001ab30  mov      w8, #0x6041
0001ab34  scvtf    s0, w19
0001ab38  movk     w8, #0x3be5, lsl #16
0001ab3c  fmov     s1, w8
0001ab40  adrp     x8, #0x20000
0001ab44  fmul     s0, s0, s1
0001ab48  str      s0, [x8, #0xcf8]
0001ab4c  b        #0x1ab68
0001ab50  adrp     x8, #0xedc000
0001ab54  adrp     x9, #0xedc000
0001ab58  adrp     x10, #0xedc000
0001ab5c  str      w19, [x8, #0x468]
0001ab60  str      wzr, [x9, #0x46c]
0001ab64  str      wzr, [x10, #0x470]
0001ab68  ldp      x29, x30, [sp, #0x20]
0001ab6c  ldr      x19, [sp, #0x30]
0001ab70  add      sp, sp, #0x40
0001ab74  ret      
0001ab78  sub      sp, sp, #0xd0
0001ab7c  str      d14, [sp, #0x30]
0001ab80  stp      d13, d12, [sp, #0x40]
0001ab84  stp      d11, d10, [sp, #0x50]
0001ab88  stp      d9, d8, [sp, #0x60]
0001ab8c  stp      x29, x30, [sp, #0x70]
0001ab90  add      x29, sp, #0x70
0001ab94  stp      x28, x27, [sp, #0x80]
0001ab98  stp      x26, x25, [sp, #0x90]
0001ab9c  stp      x24, x23, [sp, #0xa0]
0001aba0  stp      x22, x21, [sp, #0xb0]
0001aba4  stp      x20, x19, [sp, #0xc0]
0001aba8  adrp     x8, #0xed9000
0001abac  mov      w20, w2
0001abb0  mov      w21, w1
0001abb4  mov      x19, x0
0001abb8  adrp     x27, #0x20000
0001abbc  ldrb     w8, [x8, #0x42b]
0001abc0  cbz      w8, #0x1abe8
0001abc4  adrp     x2, #0x7000
0001abc8  adrp     x3, #0x6000
0001abcc  ldr      w4, [x27, #0xcf4]
0001abd0  add      x2, x2, #0x54c
0001abd4  add      x3, x3, #0x2d9
0001abd8  mov      w0, #3
0001abdc  mov      x1, xzr
0001abe0  mov      w5, w20
0001abe4  bl       #0x1dac0
0001abe8  ldr      w8, [x27, #0xcf4]
0001abec  adrp     x4, #0x20000
0001abf0  adrp     x22, #0xedc000
0001abf4  adrp     x6, #0xedc000
0001abf8  adrp     x5, #0xedc000
0001abfc  adrp     x3, #0xedc000
0001ac00  adrp     x2, #0xedc000
0001ac04  adrp     x26, #0xedc000
0001ac08  adrp     x25, #0xedc000
0001ac0c  adrp     x24, #0xedc000
0001ac10  adrp     x23, #0xedc000
0001ac14  adrp     x28, #0xedc000
0001ac18  cmp      w8, w20
0001ac1c  b.eq     #0x1ad7c
0001ac20  adrp     x8, #0x7000
0001ac24  scvtf    d8, w20
0001ac28  add      x0, sp, #0x20
0001ac2c  add      x1, sp, #0x18
0001ac30  str      w20, [x27, #0xcf4]
0001ac34  mov      x27, x6
0001ac38  ldr      d0, [x8, #0xf28]
0001ac3c  fdiv     d0, d0, d8
0001ac40  fcvt     s0, d0
0001ac44  fcvt     d0, s0
0001ac48  bl       #0x1e0b0
0001ac4c  adrp     x8, #0x7000
0001ac50  fmov     d9, #1.00000000
0001ac54  ldp      d3, d1, [sp, #0x18]
0001ac58  fmov     d10, #-2.00000000
0001ac5c  fmov     d11, #0.50000000
0001ac60  ldr      d0, [x8, #0xf00]
0001ac64  adrp     x8, #0x7000
0001ac68  add      x0, sp, #0x38
0001ac6c  add      x1, sp, #0x28
0001ac70  fsub     d4, d9, d3
0001ac74  fmul     d3, d3, d10
0001ac78  ldr      d2, [x8, #0xfd0]
0001ac7c  fdiv     d0, d0, d8
0001ac80  fmov     s8, #1.00000000
0001ac84  fmul     d1, d1, d2
0001ac88  fmul     d5, d4, d11
0001ac8c  fcvt     s3, d3
0001ac90  fcvt     s4, d4
0001ac94  fcvt     s1, d1
0001ac98  fcvt     s5, d5
0001ac9c  fneg     s3, s3
0001aca0  fadd     s2, s1, s8
0001aca4  fdiv     s2, s8, s2
0001aca8  fcvt     s0, d0
0001acac  fcvt     d0, s0
0001acb0  fmul     s5, s5, s2
0001acb4  fmul     s4, s4, s2
0001acb8  fmul     s3, s3, s2
0001acbc  fnmsub   s1, s1, s2, s2
0001acc0  str      s5, [x26, #0x43c]
0001acc4  str      s4, [x25, #0x440]
0001acc8  str      s5, [x24, #0x444]
0001accc  str      s3, [x23, #0x448]
0001acd0  str      s1, [x28, #0x44c]
0001acd4  bl       #0x1e0b0
0001acd8  adrp     x8, #0x7000
0001acdc  ldr      d0, [sp, #0x38]
0001ace0  ldr      d2, [sp, #0x28]
0001ace4  adrp     x4, #0x20000
0001ace8  mov      x6, x27
0001acec  adrp     x5, #0xedc000
0001acf0  ldr      d1, [x8, #0xf40]
0001acf4  mov      w8, #0x6041
0001acf8  fadd     d3, d2, d9
0001acfc  fmul     d2, d2, d10
0001ad00  ldr      s4, [x4, #0xcf8]
0001ad04  movk     w8, #0x3be5, lsl #16
0001ad08  fmul     d0, d0, d1
0001ad0c  adrp     x3, #0xedc000
0001ad10  adrp     x2, #0xedc000
0001ad14  fmul     d5, d3, d11
0001ad18  fcvt     s3, d3
0001ad1c  fcvt     s2, d2
0001ad20  frintz   s4, s4
0001ad24  fcvt     s0, d0
0001ad28  fmov     s6, w8
0001ad2c  adrp     x8, #0xedc000
0001ad30  fcvt     s5, d5
0001ad34  fneg     s3, s3
0001ad38  fneg     s2, s2
0001ad3c  fmul     s4, s4, s6
0001ad40  fadd     s1, s0, s8
0001ad44  str      wzr, [x8, #0x46c]
0001ad48  adrp     x8, #0xedc000
0001ad4c  str      s4, [x4, #0xcf8]
0001ad50  fdiv     s1, s8, s1
0001ad54  str      wzr, [x8, #0x470]
0001ad58  fmul     s5, s5, s1
0001ad5c  fmul     s3, s3, s1
0001ad60  fmul     s2, s2, s1
0001ad64  fnmsub   s0, s0, s1, s1
0001ad68  str      s5, [x22, #0x454]
0001ad6c  str      s3, [x27, #0x458]
0001ad70  str      s5, [x5, #0x45c]
0001ad74  str      s2, [x3, #0x460]
0001ad78  str      s0, [x2, #0x464]
0001ad7c  adrp     x8, #0xedc000
0001ad80  ldr      w9, [x8, #0x438]
0001ad84  adrp     x8, #0x7000
0001ad88  cmp      w9, #1
0001ad8c  b.lt     #0x1aec0
0001ad90  scvtf    d1, w9
0001ad94  ldr      d0, [x8, #0xea0]
0001ad98  ldr      s2, [x26, #0x43c]
0001ad9c  adrp     x10, #0xedc000
0001ada0  ldr      s3, [x25, #0x440]
0001ada4  adrp     x11, #0xedc000
0001ada8  ldr      s4, [x24, #0x444]
0001adac  adrp     x12, #0xedc000
0001adb0  ldr      s5, [x23, #0x448]
0001adb4  adrp     x13, #0xedc000
0001adb8  ldr      s16, [x28, #0x44c]
0001adbc  adrp     x14, #0xedc000
0001adc0  adrp     x15, #0xedc000
0001adc4  adrp     x16, #0xedc000
0001adc8  adrp     x17, #0xedc000
0001adcc  adrp     x1, #0x7000
0001add0  mov      w9, w21
0001add4  fmul     d0, d1, d0
0001add8  sxtw     x9, w9
0001addc  fcvt     d1, s2
0001ade0  fcvt     d2, s3
0001ade4  fcvt     d3, s4
0001ade8  fcvt     d4, s5
0001adec  fcvt     d16, s16
0001adf0  lsr      x9, x9, #3
0001adf4  ldr      d5, [x10, #0x478]
0001adf8  ldr      d22, [x11, #0x480]
0001adfc  mov      x0, #0x100000000
0001ae00  ldr      d6, [x12, #0x488]
0001ae04  ldr      d21, [x13, #0x490]
0001ae08  ldr      d7, [x14, #0x498]
0001ae0c  ldr      d19, [x15, #0x4a0]
0001ae10  ldr      d17, [x16, #0x4a8]
0001ae14  ldr      d20, [x17, #0x4b0]
0001ae18  ldr      d18, [x1, #0xf90]
0001ae1c  mov      x1, x19
0001ae20  cbz      x9, #0x1aec0
0001ae24  ldr      d23, [x1]
0001ae28  str      d5, [x11, #0x480]
0001ae2c  str      d6, [x13, #0x490]
0001ae30  sub      x9, x9, #1
0001ae34  subs     x0, x0, #1
0001ae38  fmul     d24, d23, d1
0001ae3c  str      d23, [x10, #0x478]
0001ae40  fmadd    d24, d5, d2, d24
0001ae44  fmadd    d22, d22, d3, d24
0001ae48  fmadd    d22, d6, d4, d22
0001ae4c  fmadd    d22, d21, d16, d22
0001ae50  str      d22, [x12, #0x488]
0001ae54  ldr      d24, [x1, #8]
0001ae58  fmul     d21, d24, d1
0001ae5c  fmadd    d21, d7, d2, d21
0001ae60  fmadd    d19, d19, d3, d21
0001ae64  fmul     d21, d23, d18
0001ae68  fmadd    d19, d17, d4, d19
0001ae6c  fmadd    d25, d0, d22, d21
0001ae70  fmov     d21, d6
0001ae74  fmov     d6, d22
0001ae78  fmadd    d26, d20, d16, d19
0001ae7c  fmul     d19, d24, d18
0001ae80  str      d25, [x1]
0001ae84  fmov     d20, d17
0001ae88  str      d7, [x15, #0x4a0]
0001ae8c  str      d24, [x14, #0x498]
0001ae90  fmadd    d22, d0, d26, d19
0001ae94  str      d17, [x17, #0x4b0]
0001ae98  fmov     d19, d7
0001ae9c  fmov     d7, d24
0001aea0  str      d26, [x16, #0x4a8]
0001aea4  fmov     d17, d26
0001aea8  str      d22, [x1, #8]
0001aeac  fmov     d22, d5
0001aeb0  fmov     d5, d23
0001aeb4  add      x1, x1, #0x10
0001aeb8  b.ne     #0x1ae20
0001aebc  b        #0x1b428
0001aec0  adrp     x9, #0xedc000
0001aec4  ldr      w9, [x9, #0x450]
0001aec8  cmp      w9, #1
0001aecc  b.lt     #0x1aff0
0001aed0  scvtf    d3, w9
0001aed4  ldr      d2, [x8, #0xea0]
0001aed8  ldr      s0, [x22, #0x454]
0001aedc  adrp     x9, #0xedc000
0001aee0  ldr      s1, [x6, #0x458]
0001aee4  adrp     x10, #0xedc000
0001aee8  ldr      s5, [x5, #0x45c]
0001aeec  adrp     x11, #0xedc000
0001aef0  ldr      s7, [x3, #0x460]
0001aef4  adrp     x12, #0xedc000
0001aef8  ldr      s16, [x2, #0x464]
0001aefc  adrp     x13, #0xedc000
0001af00  adrp     x14, #0xedc000
0001af04  adrp     x15, #0xedc000
0001af08  adrp     x16, #0xedc000
0001af0c  mov      w8, w21
0001af10  sxtw     x8, w8
0001af14  fcvt     d0, s0
0001af18  fcvt     d1, s1
0001af1c  fmul     d2, d3, d2
0001af20  fcvt     d5, s5
0001af24  fcvt     d7, s7
0001af28  fcvt     d16, s16
0001af2c  lsr      x8, x8, #3
0001af30  ldr      d3, [x9, #0x4b8]
0001af34  mov      x17, #0x100000000
0001af38  ldr      d21, [x10, #0x4c0]
0001af3c  mov      x0, x19
0001af40  ldr      d4, [x11, #0x4c8]
0001af44  ldr      d20, [x12, #0x4d0]
0001af48  ldr      d6, [x13, #0x4d8]
0001af4c  ldr      d18, [x14, #0x4e0]
0001af50  ldr      d17, [x15, #0x4e8]
0001af54  ldr      d19, [x16, #0x4f0]
0001af58  cbz      x8, #0x1aff0
0001af5c  ldr      d22, [x0]
0001af60  sub      x8, x8, #1
0001af64  subs     x17, x17, #1
0001af68  fmul     d23, d22, d0
0001af6c  fmadd    d23, d3, d1, d23
0001af70  fmadd    d21, d21, d5, d23
0001af74  fmadd    d21, d4, d7, d21
0001af78  fmadd    d21, d20, d16, d21
0001af7c  fmadd    d20, d2, d21, d22
0001af80  str      d20, [x0]
0001af84  str      d3, [x10, #0x4c0]
0001af88  str      d22, [x9, #0x4b8]
0001af8c  str      d4, [x12, #0x4d0]
0001af90  str      d21, [x11, #0x4c8]
0001af94  ldr      d23, [x0, #8]
0001af98  fmul     d20, d23, d0
0001af9c  fmadd    d20, d6, d1, d20
0001afa0  fmadd    d18, d18, d5, d20
0001afa4  fmov     d20, d4
0001afa8  fmov     d4, d21
0001afac  fmov     d21, d3
0001afb0  fmov     d3, d22
0001afb4  fmadd    d18, d17, d7, d18
0001afb8  fmadd    d24, d19, d16, d18
0001afbc  fmov     d18, d6
0001afc0  fmadd    d19, d2, d24, d23
0001afc4  str      d19, [x0, #8]
0001afc8  fmov     d19, d17
0001afcc  str      d6, [x14, #0x4e0]
0001afd0  fmov     d6, d23
0001afd4  str      d17, [x16, #0x4f0]
0001afd8  fmov     d17, d24
0001afdc  add      x0, x0, #0x10
0001afe0  str      d23, [x13, #0x4d8]
0001afe4  str      d24, [x15, #0x4e8]
0001afe8  b.ne     #0x1af58
0001afec  b        #0x1b428
0001aff0  ldr      s0, [x4, #0xcf8]
0001aff4  fcmp     s0, #0.0
0001aff8  b.le     #0x1b100
0001affc  mov      x8, #0x3333333333333333
0001b000  adrp     x9, #0x7000
0001b004  movk     x8, #0x3fe3, lsl #48
0001b008  fcvt     d0, s0
0001b00c  fmov     d8, #1.00000000
0001b010  ldr      d2, [x9, #0xf08]
0001b014  fmov     d1, x8
0001b018  sxtw     x8, w21
0001b01c  lsr      x22, x8, #3
0001b020  fmadd    d1, d0, d1, d8
0001b024  fmul     d0, d0, d2
0001b028  str      q1, [sp]
0001b02c  bl       #0x1e070
0001b030  mov      w8, #0x7fffffff
0001b034  fadd     d0, d0, d8
0001b038  cmp      x22, x8
0001b03c  csel     x8, x22, x8, lo
0001b040  cmp      x8, #2
0001b044  b.hs     #0x1b058
0001b048  ldr      q6, [sp]
0001b04c  mov      x9, xzr
0001b050  mov      x8, x19
0001b054  b        #0x1b0b4
0001b058  add      x8, x8, #1
0001b05c  mov      w9, #2
0001b060  and      x10, x8, #1
0001b064  tst      x8, #1
0001b068  csel     x9, x9, x10, eq
0001b06c  mov      x11, x19
0001b070  sub      x9, x8, x9
0001b074  ldr      q6, [sp]
0001b078  fmov     v1.2d, #0.50000000
0001b07c  mov      x10, x9
0001b080  add      x8, x19, x9, lsl #4
0001b084  ld2      {v2.2d, v3.2d}, [x11]
0001b088  subs     x10, x10, #2
0001b08c  fmul     v4.2d, v2.2d, v1.2d
0001b090  fmul     v2.2d, v3.2d, v1.2d
0001b094  fadd     v3.2d, v2.2d, v4.2d
0001b098  fsub     v2.2d, v4.2d, v2.2d
0001b09c  fmul     v3.2d, v3.2d, v6.d[0]
0001b0a0  fmul     v2.2d, v2.2d, v0.d[0]
0001b0a4  fadd     v4.2d, v3.2d, v2.2d
0001b0a8  fsub     v5.2d, v3.2d, v2.2d
0001b0ac  st2      {v4.2d, v5.2d}, [x11], #32
0001b0b0  b.ne     #0x1b084
0001b0b4  mov      x11, #-0xffffffff80000000
0001b0b8  sub      x10, x22, x9
0001b0bc  add      x9, x9, x11
0001b0c0  fmov     d1, #0.50000000
0001b0c4  cbz      x10, #0x1b100
0001b0c8  ldp      d2, d3, [x8]
0001b0cc  sub      x10, x10, #1
0001b0d0  adds     x9, x9, #1
0001b0d4  fmul     d2, d2, d1
0001b0d8  fmul     d3, d3, d1
0001b0dc  fadd     d4, d3, d2
0001b0e0  fsub     d2, d2, d3
0001b0e4  fmul     d3, d4, d6
0001b0e8  fmul     d2, d2, d0
0001b0ec  fadd     d4, d3, d2
0001b0f0  fsub     d2, d3, d2
0001b0f4  stp      d4, d2, [x8], #0x10
0001b0f8  b.hs     #0x1b428
0001b0fc  b        #0x1b0c4
0001b100  adrp     x8, #0xedc000
0001b104  ldr      w8, [x8, #0x468]
0001b108  cmp      w8, #1
0001b10c  b.lt     #0x1b42c
0001b110  adds     w21, w21, w21
0001b114  b.vs     #0x1b45c
0001b118  cmp      w21, #0
0001b11c  sxtw     x9, w20
0001b120  cinc     w8, w21, lt
0001b124  fmov     s1, #-20.00000000
0001b128  sbfx     x8, x8, #1, #0x1f
0001b12c  fmov     s2, #-4.00000000
0001b130  lsr      x8, x8, #3
0001b134  udiv     x8, x9, x8
0001b138  ucvtf    s0, x8
0001b13c  fdiv     s1, s1, s0
0001b140  fdiv     s8, s2, s0
0001b144  fcvt     d0, s1
0001b148  bl       #0x1e080
0001b14c  fcvt     d1, s8
0001b150  fcvt     s10, d0
0001b154  fmov     d0, d1
0001b158  bl       #0x1e080
0001b15c  adrp     x11, #0x7000
0001b160  sxtw     x9, w21
0001b164  movi     d1, #0000000000000000
0001b168  lsr      x20, x9, #3
0001b16c  mov      x9, #0x200000
0001b170  fcvt     s11, d0
0001b174  mov      x10, #0x200000
0001b178  movi     d0, #0000000000000000
0001b17c  mov      x8, xzr
0001b180  movk     x9, #0xbe00, lsl #48
0001b184  movk     x10, #0x3e00, lsl #48
0001b188  ldr      d2, [x11, #0xf88]
0001b18c  mov      x11, #-0x8000000000000000
0001b190  mov      w12, #-0xffffffff80000000
0001b194  cmp      x20, x8
0001b198  b.eq     #0x1b1e0
0001b19c  ldr      d3, [x19, x8, lsl #3]
0001b1a0  fmov     d4, x9
0001b1a4  fmov     d5, x10
0001b1a8  fcmp     d3, #0.0
0001b1ac  fcsel    d4, d5, d4, ge
0001b1b0  tst      x8, #1
0001b1b4  add      x8, x8, #1
0001b1b8  fmul     d3, d4, d3
0001b1bc  fmov     d4, x11
0001b1c0  fmaxnm   d3, d3, d2
0001b1c4  fcsel    d5, d3, d4, eq
0001b1c8  fcsel    d3, d4, d3, eq
0001b1cc  cmp      x8, x12
0001b1d0  fadd     d1, d5, d1
0001b1d4  fadd     d0, d3, d0
0001b1d8  b.ne     #0x1b194
0001b1dc  b        #0x1b428
0001b1e0  fmov     d2, #16.00000000
0001b1e4  scvtf    d3, w21
0001b1e8  fmul     d1, d1, d2
0001b1ec  fmul     d0, d0, d2
0001b1f0  fdiv     d9, d1, d3
0001b1f4  fdiv     d8, d0, d3
0001b1f8  fmov     d0, d9
0001b1fc  bl       #0x1e090
0001b200  fmov     d14, #20.00000000
0001b204  fmov     s2, #-1.00000000
0001b208  movi     d12, #0000000000000000
0001b20c  movi     d13, #0000000000000000
0001b210  fmul     d0, d0, d14
0001b214  fcvt     s1, d0
0001b218  fmov     s0, #10.00000000
0001b21c  fadd     s0, s1, s0
0001b220  fcmp     s0, s2
0001b224  b.lt     #0x1b260
0001b228  fmov     s2, #1.00000000
0001b22c  fccmp    s0, s2, #0, ge
0001b230  b.le     #0x1b248
0001b234  fmov     d13, d9
0001b238  fcmp     s0, s2
0001b23c  b.le     #0x1b260
0001b240  fmov     s1, #-0.75000000
0001b244  b        #0x1b258
0001b248  fmov     s0, #11.00000000
0001b24c  fadd     s0, s1, s0
0001b250  fmov     s1, #-0.18750000
0001b254  fmul     s0, s0, s0
0001b258  fmul     s0, s0, s1
0001b25c  fcvt     d13, s0
0001b260  fmov     d0, d8
0001b264  bl       #0x1e090
0001b268  fmul     d0, d0, d14
0001b26c  fmov     d2, #-1.00000000
0001b270  fcvt     s0, d0
0001b274  fcvt     d1, s0
0001b278  fmov     d0, #10.00000000
0001b27c  fadd     d0, d1, d0
0001b280  fcmp     d0, d2
0001b284  b.lt     #0x1b2bc
0001b288  fmov     d2, #1.00000000
0001b28c  fccmp    d0, d2, #0, ge
0001b290  b.le     #0x1b2a8
0001b294  fmov     d12, d8
0001b298  fcmp     d0, d2
0001b29c  b.le     #0x1b2bc
0001b2a0  fmov     d1, #-0.75000000
0001b2a4  b        #0x1b2b8
0001b2a8  fmov     d0, #11.00000000
0001b2ac  fadd     d0, d1, d0
0001b2b0  fmov     d1, #-0.18750000
0001b2b4  fmul     d0, d0, d0
0001b2b8  fmul     d12, d0, d1
0001b2bc  adrp     x8, #0xedc000
0001b2c0  ldr      s0, [x8, #0x46c]
0001b2c4  fcmp     s0, #0.0
0001b2c8  b.ne     #0x1b2dc
0001b2cc  fcvt     s1, d12
0001b2d0  fcvt     s0, d13
0001b2d4  adrp     x9, #0xedc000
0001b2d8  str      s1, [x9, #0x470]
0001b2dc  adrp     x9, #0xedc000
0001b2e0  fcvt     d1, s0
0001b2e4  fmov     s4, #1.00000000
0001b2e8  adrp     x10, #0x7000
0001b2ec  ldr      s2, [x9, #0x470]
0001b2f0  fcmp     d13, d1
0001b2f4  ldr      d9, [x10, #0xff0]
0001b2f8  fcvt     d3, s2
0001b2fc  fcsel    s1, s11, s10, gt
0001b300  fcmp     d12, d3
0001b304  fmul     s0, s0, s1
0001b308  fsub     s1, s4, s1
0001b30c  fcsel    s3, s11, s10, gt
0001b310  fcvt     d0, s0
0001b314  fcvt     d1, s1
0001b318  fmul     s2, s2, s3
0001b31c  fsub     s3, s4, s3
0001b320  fmadd    d0, d13, d1, d0
0001b324  fcvt     d2, s2
0001b328  fcvt     d3, s3
0001b32c  fcvt     s1, d0
0001b330  fmul     d0, d0, d9
0001b334  fmadd    d8, d12, d3, d2
0001b338  str      s1, [x8, #0x46c]
0001b33c  fcvt     s2, d8
0001b340  str      s2, [x9, #0x470]
0001b344  bl       #0x1e070
0001b348  fmul     d1, d8, d9
0001b34c  str      q0, [sp]
0001b350  fmov     d0, d1
0001b354  bl       #0x1e070
0001b358  mov      w8, #0x7fffffff
0001b35c  cmp      x20, x8
0001b360  csel     x8, x20, x8, lo
0001b364  cmp      x8, #4
0001b368  b.hs     #0x1b378
0001b36c  ldr      q16, [sp]
0001b370  mov      x8, xzr
0001b374  b        #0x1b3f4
0001b378  add      x8, x8, #1
0001b37c  mov      w9, #4
0001b380  and      x10, x8, #3
0001b384  tst      x8, #3
0001b388  adrp     x11, #0x8000
0001b38c  csel     x10, x9, x10, eq
0001b390  mov      w12, #1
0001b394  sub      x8, x8, x10
0001b398  ldr      q16, [sp]
0001b39c  dup      v4.2d, v0.d[0]
0001b3a0  ldr      q1, [x11, #0xa0]
0001b3a4  add      x10, x19, x8, lsl #3
0001b3a8  add      x11, x19, #0x10
0001b3ac  dup      v2.2d, x12
0001b3b0  mov      x12, x8
0001b3b4  dup      v3.2d, v16.d[0]
0001b3b8  and      v5.16b, v1.16b, v2.16b
0001b3bc  subs     x12, x12, #4
0001b3c0  ldp      q6, q7, [x11, #-0x10]
0001b3c4  cmeq     v5.2d, v5.2d, #0
0001b3c8  bsl      v5.16b, v3.16b, v4.16b
0001b3cc  fcvtn    v5.2s, v5.2d
0001b3d0  fcvtl    v5.2d, v5.2s
0001b3d4  fmul     v6.2d, v6.2d, v5.2d
0001b3d8  fmul     v5.2d, v7.2d, v5.2d
0001b3dc  dup      v7.2d, x9
0001b3e0  add      v1.2d, v1.2d, v7.2d
0001b3e4  stp      q6, q5, [x11, #-0x10]
0001b3e8  add      x11, x11, #0x20
0001b3ec  b.ne     #0x1b3b8
0001b3f0  mov      x19, x10
0001b3f4  mov      w9, #-0xffffffff80000000
0001b3f8  cmp      x20, x8
0001b3fc  b.eq     #0x1b42c
0001b400  tst      x8, #1
0001b404  ldr      d2, [x19]
0001b408  fcsel    d1, d16, d0, eq
0001b40c  add      x8, x8, #1
0001b410  cmp      x8, x9
0001b414  fcvt     s1, d1
0001b418  fcvt     d1, s1
0001b41c  fmul     d1, d2, d1
0001b420  str      d1, [x19], #8
0001b424  b.ne     #0x1b3f8
0001b428  bl       #0x1daf0
0001b42c  ldp      x20, x19, [sp, #0xc0]
0001b430  ldp      x22, x21, [sp, #0xb0]
0001b434  ldp      x24, x23, [sp, #0xa0]
0001b438  ldp      x26, x25, [sp, #0x90]
0001b43c  ldp      x28, x27, [sp, #0x80]
0001b440  ldp      x29, x30, [sp, #0x70]
0001b444  ldp      d9, d8, [sp, #0x60]
0001b448  ldp      d11, d10, [sp, #0x50]
0001b44c  ldp      d13, d12, [sp, #0x40]
0001b450  ldr      d14, [sp, #0x30]
0001b454  add      sp, sp, #0xd0
0001b458  ret      
0001b45c  bl       #0x1db90
0001b460  adrp     x8, #0xedc000
0001b464  adrp     x9, #0xedc000
0001b468  adrp     x10, #0x20000
0001b46c  ldr      w8, [x8, #0x438]
0001b470  ldr      w9, [x9, #0x450]
0001b474  ldr      s0, [x10, #0xcf8]
0001b478  adrp     x10, #0xedc000
0001b47c  cmp      w8, #0
0001b480  cset     w8, gt
0001b484  cmp      w9, #0
0001b488  cset     w9, gt
0001b48c  fcmp     s0, #0.0
0001b490  ldr      w10, [x10, #0x468]
0001b494  orr      w8, w8, w9
0001b498  cset     w9, gt
0001b49c  cmp      w10, #0
0001b4a0  orr      w8, w8, w9
0001b4a4  cset     w9, gt
0001b4a8  orr      w0, w8, w9
0001b4ac  ret      
0001b4b0  mov      x8, #-0x3e20000000000000
0001b4b4  fmov     d1, x8
0001b4b8  mov      x8, #0xffffffc00000
0001b4bc  movk     x8, #0x41df, lsl #48
0001b4c0  fmaxnm   d0, d0, d1
0001b4c4  fmov     d1, x8
0001b4c8  fminnm   d0, d0, d1
0001b4cc  fcvtzs   w0, d0
0001b4d0  ret      
0001b4d4  str      d14, [sp, #-0x60]!
0001b4d8  stp      d13, d12, [sp, #0x10]
0001b4dc  stp      d11, d10, [sp, #0x20]
0001b4e0  stp      d9, d8, [sp, #0x30]
0001b4e4  stp      x29, x30, [sp, #0x40]
0001b4e8  add      x29, sp, #0x40
0001b4ec  stp      x20, x19, [sp, #0x50]
0001b4f0  cmp      w0, #0xa
0001b4f4  b.hs     #0x1b834
0001b4f8  sxtw     x19, w0
0001b4fc  adrp     x8, #0xedc000
0001b500  lsl      x20, x19, #2
0001b504  add      x8, x8, #0x4f8
0001b508  ldr      s0, [x8, x20]
0001b50c  adrp     x8, #0x7000
0001b510  ldr      d1, [x8, #0xff0]
0001b514  fcvt     d0, s0
0001b518  fmul     d0, d0, d1
0001b51c  bl       #0x1e070
0001b520  adrp     x8, #0x20000
0001b524  fsqrt    d0, d0
0001b528  add      x8, x8, #0xcfc
0001b52c  ldr      s1, [x8, x20]
0001b530  adrp     x8, #0x20000
0001b534  ldr      s2, [x8, #0xd24]
0001b538  adrp     x8, #0x7000
0001b53c  sshll    v1.2d, v1.2s, #0
0001b540  sshll    v2.2d, v2.2s, #0
0001b544  ldr      d3, [x8, #0xfb0]
0001b548  scvtf    d1, d1
0001b54c  scvtf    d2, d2
0001b550  fmul     d1, d1, d3
0001b554  fcvt     s10, d0
0001b558  fdiv     d1, d1, d2
0001b55c  fcvt     s1, d1
0001b560  fcvt     d8, s1
0001b564  fmov     d0, d8
0001b568  bl       #0x1e0c0
0001b56c  nop      
0001b570  adr      x8, #0x20d2c
0001b574  ldr      s1, [x8, x20]
0001b578  adrp     x8, #0xedc000
0001b57c  add      x8, x8, #0x520
0001b580  ldr      w8, [x8, x20]
0001b584  fadd     s1, s1, s1
0001b588  cmp      w8, #6
0001b58c  fcvt     d1, s1
0001b590  fdiv     d0, d0, d1
0001b594  fcvt     s9, d0
0001b598  b.hi     #0x1b5b4
0001b59c  nop      
0001b5a0  adr      x9, #0x8104
0001b5a4  adr      x10, #0x1b5b4
0001b5a8  ldrb     w11, [x9, x8]
0001b5ac  add      x10, x10, x11, lsl #2
0001b5b0  br       x10
0001b5b4  fmul     s11, s9, s10
0001b5b8  fmov     d0, d8
0001b5bc  fmov     s13, #1.00000000
0001b5c0  fadd     s14, s11, s13
0001b5c4  bl       #0x1e0a0
0001b5c8  fdiv     s1, s9, s10
0001b5cc  fmov     d2, #-2.00000000
0001b5d0  fsub     s10, s13, s11
0001b5d4  fmov     s9, s14
0001b5d8  fmul     d0, d0, d2
0001b5dc  fcvt     s0, d0
0001b5e0  fadd     s12, s1, s13
0001b5e4  fsub     s11, s13, s1
0001b5e8  b        #0x1b7d4
0001b5ec  fmov     s0, #1.00000000
0001b5f0  fmov     s1, #-1.00000000
0001b5f4  fcvt     d11, s10
0001b5f8  fadd     s0, s10, s0
0001b5fc  fadd     s1, s10, s1
0001b600  fcvt     d12, s0
0001b604  fmov     d0, d8
0001b608  fcvt     d13, s1
0001b60c  bl       #0x1e0a0
0001b610  fsqrt    d1, d11
0001b614  fcvt     d2, s9
0001b618  fmul     d4, d0, d13
0001b61c  fmov     s3, #-2.00000000
0001b620  fmul     d0, d0, d12
0001b624  fadd     d2, d2, d2
0001b628  fmul     s3, s10, s3
0001b62c  fadd     d5, d4, d12
0001b630  fsub     d4, d12, d4
0001b634  fmul     d1, d1, d2
0001b638  fcvt     d2, s3
0001b63c  fadd     d3, d0, d13
0001b640  fsub     d0, d13, d0
0001b644  fadd     d6, d1, d5
0001b648  fsub     d5, d5, d1
0001b64c  fmul     d2, d3, d2
0001b650  fadd     d3, d1, d4
0001b654  fadd     d0, d0, d0
0001b658  fsub     d4, d4, d1
0001b65c  fmul     d6, d6, d11
0001b660  fmul     d5, d5, d11
0001b664  fcvt     s1, d2
0001b668  fcvt     s12, d3
0001b66c  fcvt     s0, d0
0001b670  fcvt     s11, d4
0001b674  b        #0x1b75c
0001b678  fmov     d0, d8
0001b67c  fmov     s11, #1.00000000
0001b680  fneg     s10, s9
0001b684  fadd     s12, s9, s11
0001b688  bl       #0x1e0a0
0001b68c  fmov     d1, #-2.00000000
0001b690  fsub     s11, s11, s9
0001b694  fmul     d0, d0, d1
0001b698  movi     d1, #0000000000000000
0001b69c  fcvt     s0, d0
0001b6a0  b        #0x1b7d8
0001b6a4  fmov     d0, d8
0001b6a8  bl       #0x1e0a0
0001b6ac  fmov     d1, #1.00000000
0001b6b0  fmov     d2, #0.50000000
0001b6b4  fmov     d3, #-2.00000000
0001b6b8  fmov     s4, #1.00000000
0001b6bc  fsub     d1, d1, d0
0001b6c0  fmul     d0, d0, d3
0001b6c4  fmul     d2, d1, d2
0001b6c8  fcvt     s1, d1
0001b6cc  fcvt     s10, d2
0001b6d0  b        #0x1b798
0001b6d4  fmov     s0, #1.00000000
0001b6d8  fmov     s1, #-1.00000000
0001b6dc  fcvt     d11, s10
0001b6e0  fadd     s0, s10, s0
0001b6e4  fadd     s1, s10, s1
0001b6e8  fcvt     d12, s0
0001b6ec  fmov     d0, d8
0001b6f0  fcvt     d13, s1
0001b6f4  bl       #0x1e0a0
0001b6f8  fsqrt    d1, d11
0001b6fc  fcvt     d2, s9
0001b700  fmul     d3, d0, d13
0001b704  fadd     s4, s10, s10
0001b708  fmul     d0, d0, d12
0001b70c  fmov     d7, #-2.00000000
0001b710  fadd     d2, d2, d2
0001b714  fsub     d5, d12, d3
0001b718  fadd     d3, d3, d12
0001b71c  fmul     d1, d1, d2
0001b720  fcvt     d2, s4
0001b724  fsub     d4, d13, d0
0001b728  fadd     d0, d0, d13
0001b72c  fadd     d6, d1, d5
0001b730  fsub     d5, d5, d1
0001b734  fmul     d2, d4, d2
0001b738  fadd     d4, d1, d3
0001b73c  fmul     d0, d0, d7
0001b740  fsub     d3, d3, d1
0001b744  fmul     d6, d6, d11
0001b748  fmul     d5, d5, d11
0001b74c  fcvt     s1, d2
0001b750  fcvt     s12, d4
0001b754  fcvt     s0, d0
0001b758  fcvt     s11, d3
0001b75c  fcvt     s9, d6
0001b760  fcvt     s10, d5
0001b764  b        #0x1b7d8
0001b768  fmov     d0, d8
0001b76c  bl       #0x1e0a0
0001b770  fmov     d1, #1.00000000
0001b774  fmov     d2, #0.50000000
0001b778  fmov     d3, #-2.00000000
0001b77c  fmov     s4, #1.00000000
0001b780  fadd     d1, d0, d1
0001b784  fmul     d0, d0, d3
0001b788  fmul     d2, d1, d2
0001b78c  fcvt     s1, d1
0001b790  fcvt     s10, d2
0001b794  fneg     s1, s1
0001b798  fadd     s12, s9, s4
0001b79c  fcvt     s0, d0
0001b7a0  fsub     s11, s4, s9
0001b7a4  fmov     s9, s10
0001b7a8  b        #0x1b7d8
0001b7ac  fmov     d0, d8
0001b7b0  fmov     s10, #1.00000000
0001b7b4  fsub     s11, s10, s9
0001b7b8  bl       #0x1e0a0
0001b7bc  fmov     d1, #-2.00000000
0001b7c0  fadd     s12, s9, s10
0001b7c4  fmov     s9, s11
0001b7c8  fmul     d0, d0, d1
0001b7cc  fmov     s10, s12
0001b7d0  fcvt     s0, d0
0001b7d4  fmov     s1, s0
0001b7d8  fmov     s2, #1.00000000
0001b7dc  fneg     s0, s0
0001b7e0  fneg     s3, s11
0001b7e4  mov      w8, #0x14
0001b7e8  adrp     x9, #0xedc000
0001b7ec  fdiv     s2, s2, s12
0001b7f0  add      x9, x9, #0x548
0001b7f4  madd     x8, x19, x8, x9
0001b7f8  ldp      x20, x19, [sp, #0x50]
0001b7fc  ldp      x29, x30, [sp, #0x40]
0001b800  ldp      d13, d12, [sp, #0x10]
0001b804  fmul     s4, s9, s2
0001b808  fmul     s1, s1, s2
0001b80c  fmul     s5, s10, s2
0001b810  fmul     s0, s0, s2
0001b814  fmul     s2, s3, s2
0001b818  ldp      d9, d8, [sp, #0x30]
0001b81c  stp      s4, s1, [x8]
0001b820  ldp      d11, d10, [sp, #0x20]
0001b824  stp      s5, s0, [x8, #8]
0001b828  str      s2, [x8, #0x10]
0001b82c  ldr      d14, [sp], #0x60
0001b830  ret      
0001b834  mov      w0, #0x12
0001b838  bl       #0x1dfe0
0001b83c  stp      d9, d8, [sp, #-0x20]!
0001b840  stp      x29, x30, [sp, #0x10]
0001b844  add      x29, sp, #0x10
0001b848  mov      w8, #0xcccd
0001b84c  fmov     s8, s0
0001b850  movk     w8, #0x3d4c, lsl #16
0001b854  fmov     s0, w8
0001b858  adrp     x8, #0x7000
0001b85c  fmul     s0, s8, s0
0001b860  ldr      d9, [x8, #0xfd8]
0001b864  adrp     x8, #0xedc000
0001b868  fcvt     d0, s0
0001b86c  str      s8, [x8, #0x610]
0001b870  fmul     d0, d0, d9
0001b874  bl       #0x1e070
0001b878  mov      w8, #0xcccd
0001b87c  movk     w8, #0xbd4c, lsl #16
0001b880  fmov     s1, w8
0001b884  fmul     s1, s8, s1
0001b888  fcvt     d1, s1
0001b88c  fmul     d1, d1, d9
0001b890  fmov     d9, d0
0001b894  fmov     d0, d1
0001b898  bl       #0x1e070
0001b89c  fcmp     s8, #0.0
0001b8a0  adrp     x8, #0x20000
0001b8a4  ldp      x29, x30, [sp, #0x10]
0001b8a8  fcsel    d0, d9, d0, gt
0001b8ac  fcvt     s0, d0
0001b8b0  str      s0, [x8, #0xd28]
0001b8b4  ldp      d9, d8, [sp], #0x20
0001b8b8  ret      
0001b8bc  stp      x29, x30, [sp, #-0x10]!
0001b8c0  mov      x29, sp
0001b8c4  cmp      w0, #0xa
0001b8c8  b.hs     #0x1b944
0001b8cc  mov      w8, #0xd70a
0001b8d0  mov      w10, #0xd70a
0001b8d4  movk     w8, #0x3c23, lsl #16
0001b8d8  movk     w10, #0xbc23, lsl #16
0001b8dc  sxtw     x9, w0
0001b8e0  lsl      x9, x9, #2
0001b8e4  fmov     s2, w8
0001b8e8  adrp     x8, #0xedc000
0001b8ec  add      x8, x8, #0x614
0001b8f0  fcmp     s0, s2
0001b8f4  fmov     s2, w10
0001b8f8  nop      
0001b8fc  adr      x10, #0x20cfc
0001b900  cset     w11, gt
0001b904  fcmp     s0, s2
0001b908  str      w1, [x10, x9]
0001b90c  adrp     x10, #0xedc000
0001b910  add      x10, x10, #0x4f8
0001b914  str      s0, [x10, x9]
0001b918  nop      
0001b91c  adr      x10, #0x20d2c
0001b920  str      s1, [x10, x9]
0001b924  cset     w10, lt
0001b928  orr      w10, w11, w10
0001b92c  adrp     x11, #0xedc000
0001b930  add      x11, x11, #0x520
0001b934  str      w10, [x8, x9]
0001b938  str      w2, [x11, x9]
0001b93c  ldp      x29, x30, [sp], #0x10
0001b940  b        #0x1dec0
0001b944  mov      w0, #0x12
0001b948  bl       #0x1dfe0
0001b94c  sub      sp, sp, #0x70
0001b950  stp      x29, x30, [sp, #0x10]
0001b954  add      x29, sp, #0x10
0001b958  stp      x28, x27, [sp, #0x20]
0001b95c  stp      x26, x25, [sp, #0x30]
0001b960  stp      x24, x23, [sp, #0x40]
0001b964  stp      x22, x21, [sp, #0x50]
0001b968  stp      x20, x19, [sp, #0x60]
0001b96c  adrp     x9, #0x20000
0001b970  mov      w22, w3
0001b974  mov      w19, w2
0001b978  mov      x25, x1
0001b97c  mov      x21, x0
0001b980  ldr      w8, [x9, #0xd24]
0001b984  cmp      w8, w4
0001b988  b.eq     #0x1b9e0
0001b98c  mov      w0, wzr
0001b990  str      w4, [x9, #0xd24]
0001b994  bl       #0x1dec0
0001b998  mov      w0, #1
0001b99c  bl       #0x1dec0
0001b9a0  mov      w0, #2
0001b9a4  bl       #0x1dec0
0001b9a8  mov      w0, #3
0001b9ac  bl       #0x1dec0
0001b9b0  mov      w0, #4
0001b9b4  bl       #0x1dec0
0001b9b8  mov      w0, #5
0001b9bc  bl       #0x1dec0
0001b9c0  mov      w0, #6
0001b9c4  bl       #0x1dec0
0001b9c8  mov      w0, #7
0001b9cc  bl       #0x1dec0
0001b9d0  mov      w0, #8
0001b9d4  bl       #0x1dec0
0001b9d8  mov      w0, #9
0001b9dc  bl       #0x1dec0
0001b9e0  cbz      w22, #0x1ba68
0001b9e4  cmp      w22, #1
0001b9e8  b.eq     #0x1bad0
0001b9ec  cmp      w22, #3
0001b9f0  b.ne     #0x1bb28
0001b9f4  mov      w8, w19
0001b9f8  mov      w10, #0xfffffff
0001b9fc  sxtw     x8, w8
0001ba00  cmp      x8, #0
0001ba04  csel     x9, x8, xzr, gt
0001ba08  add      x9, x9, #7
0001ba0c  lsr      x9, x9, #3
0001ba10  cmp      x9, x10
0001ba14  csel     x9, x9, x10, lo
0001ba18  cmp      x9, #4
0001ba1c  b.lo     #0x1ba5c
0001ba20  cmp      x8, #0
0001ba24  mov      w11, #0xfffffff
0001ba28  csel     x10, x8, xzr, gt
0001ba2c  add      x10, x10, #7
0001ba30  lsr      x10, x10, #3
0001ba34  cmp      x10, x11
0001ba38  csel     x10, x10, x11, lo
0001ba3c  lsl      x10, x10, #3
0001ba40  add      x10, x10, #8
0001ba44  add      x11, x21, x10
0001ba48  cmp      x11, x25
0001ba4c  b.ls     #0x1bb78
0001ba50  add      x10, x25, x10
0001ba54  cmp      x10, x21
0001ba58  b.ls     #0x1bb78
0001ba5c  mov      x9, xzr
0001ba60  mov      x10, x25
0001ba64  b        #0x1bbc0
0001ba68  cmp      w19, #1
0001ba6c  b.lt     #0x1bc88
0001ba70  mov      w8, w19
0001ba74  sxtw     x8, w8
0001ba78  sub      x9, x8, #1
0001ba7c  lsr      x10, x9, #1
0001ba80  mov      w9, #0x1fffffff
0001ba84  cmp      x10, x9
0001ba88  csel     x9, x10, x9, lo
0001ba8c  cmp      x9, #0x10
0001ba90  b.lo     #0x1bac0
0001ba94  mov      w11, #0x1fffffff
0001ba98  cmp      x10, x11
0001ba9c  csel     x10, x10, x11, lo
0001baa0  add      x11, x21, x10, lsl #1
0001baa4  add      x11, x11, #2
0001baa8  cmp      x11, x25
0001baac  b.ls     #0x1bbfc
0001bab0  add      x10, x25, x10, lsl #2
0001bab4  add      x10, x10, #4
0001bab8  cmp      x10, x21
0001babc  b.ls     #0x1bbfc
0001bac0  mov      x9, xzr
0001bac4  mov      x11, xzr
0001bac8  mov      x10, x21
0001bacc  b        #0x1bc40
0001bad0  cmp      w19, #1
0001bad4  b.lt     #0x1bafc
0001bad8  mov      w8, w19
0001badc  mov      x9, x25
0001bae0  ldrh     w10, [x21]
0001bae4  subs     w8, w8, #1
0001bae8  ldrb     w11, [x21, #2]
0001baec  add      x21, x21, #3
0001baf0  bfi      w10, w11, #0x10, #8
0001baf4  str      w10, [x9], #4
0001baf8  b.ne     #0x1bae0
0001bafc  mov      w8, #0x5556
0001bb00  movk     w8, #0x5555, lsl #16
0001bb04  smull    x8, w19, w8
0001bb08  lsr      x9, x8, #0x3f
0001bb0c  lsr      x8, x8, #0x20
0001bb10  add      w8, w8, w9
0001bb14  sbfiz    x8, x8, #2, #0x20
0001bb18  mov      w19, w8
0001bb1c  cmp      x8, w8, sxtw
0001bb20  b.eq     #0x1bc90
0001bb24  b        #0x1c130
0001bb28  cmp      w19, #1
0001bb2c  b.lt     #0x1bc90
0001bb30  mov      w8, w19
0001bb34  cmp      w19, #8
0001bb38  b.lo     #0x1bb54
0001bb3c  add      x9, x21, x8
0001bb40  cmp      x9, x25
0001bb44  b.ls     #0x1c0b8
0001bb48  add      x9, x25, x8
0001bb4c  cmp      x9, x21
0001bb50  b.ls     #0x1c0b8
0001bb54  mov      x9, xzr
0001bb58  add      x10, x25, x9
0001bb5c  add      x11, x21, x9
0001bb60  sub      x8, x8, x9
0001bb64  ldrb     w9, [x11], #1
0001bb68  subs     x8, x8, #1
0001bb6c  strb     w9, [x10], #1
0001bb70  b.ne     #0x1bb64
0001bb74  b        #0x1bc90
0001bb78  add      x10, x9, #1
0001bb7c  mov      w11, #4
0001bb80  and      x12, x10, #3
0001bb84  tst      x10, #3
0001bb88  csel     x11, x11, x12, eq
0001bb8c  mvn      x12, x9
0001bb90  sub      x10, x10, x11
0001bb94  add      x11, x12, x11
0001bb98  lsl      x9, x10, #3
0001bb9c  mov      x12, x21
0001bba0  add      x10, x25, x9
0001bba4  mov      x13, x25
0001bba8  ld2      {v0.4s, v1.4s}, [x12], #32
0001bbac  fcvtzs   v2.4s, v0.4s, #0x1f
0001bbb0  adds     x11, x11, #4
0001bbb4  fcvtzs   v3.4s, v1.4s, #0x1f
0001bbb8  st2      {v2.4s, v3.4s}, [x13], #32
0001bbbc  b.ne     #0x1bba8
0001bbc0  mov      w11, #-0xffffffff80000000
0001bbc4  cmp      x9, x8
0001bbc8  b.ge     #0x1bc90
0001bbcc  add      x12, x21, x9
0001bbd0  add      x9, x9, #8
0001bbd4  cmp      w9, w11
0001bbd8  ldr      s0, [x12]
0001bbdc  fcvtzs   w13, s0, #0x1f
0001bbe0  str      w13, [x10]
0001bbe4  ldr      s0, [x12, #4]
0001bbe8  fcvtzs   w12, s0, #0x1f
0001bbec  str      w12, [x10, #4]
0001bbf0  add      x10, x10, #8
0001bbf4  b.ne     #0x1bbc4
0001bbf8  bl       #0x1daf0
0001bbfc  add      x9, x9, #1
0001bc00  mov      w10, #0x10
0001bc04  and      x11, x9, #0xf
0001bc08  tst      x9, #0xf
0001bc0c  csel     x10, x10, x11, eq
0001bc10  mov      x13, x21
0001bc14  sub      x12, x9, x10
0001bc18  mov      x14, x25
0001bc1c  movi     v0.2d, #0000000000000000
0001bc20  lsl      x9, x12, #1
0001bc24  lsl      x11, x12, #2
0001bc28  add      x10, x21, x9
0001bc2c  ld2      {v2.16b, v3.16b}, [x13], #32
0001bc30  mov      v1.16b, v0.16b
0001bc34  subs     x12, x12, #0x10
0001bc38  st4      {v0.16b, v1.16b, v2.16b, v3.16b}, [x14], #64
0001bc3c  b.ne     #0x1bc2c
0001bc40  mov      x13, #-0xfffc
0001bc44  add      x14, x11, x25
0001bc48  movk     x13, #0x8000, lsl #16
0001bc4c  add      x12, x21, #1
0001bc50  add      x11, x11, x13
0001bc54  add      x13, x14, #1
0001bc58  sturh    wzr, [x13, #-1]
0001bc5c  ldrb     w14, [x10]
0001bc60  strb     w14, [x13, #1]
0001bc64  ldrb     w14, [x12, x9]
0001bc68  strb     w14, [x13, #2]
0001bc6c  cbz      x11, #0x1bbf8
0001bc70  add      x10, x10, #2
0001bc74  add      x9, x9, #2
0001bc78  add      x11, x11, #4
0001bc7c  add      x13, x13, #4
0001bc80  cmp      x9, x8
0001bc84  b.lt     #0x1bc58
0001bc88  adds     w19, w19, w19
0001bc8c  b.vs     #0x1c130
0001bc90  asr      w13, w19, #2
0001bc94  cmp      w19, #4
0001bc98  b.lt     #0x1bd1c
0001bc9c  adrp     x8, #0x20000
0001bca0  fmov     d1, #1.00000000
0001bca4  cmp      w13, #1
0001bca8  mov      x10, #0xffffffc00000
0001bcac  mov      x9, #-0x3e20000000000000
0001bcb0  movk     x10, #0x41df, lsl #48
0001bcb4  ldr      s0, [x8, #0xd28]
0001bcb8  adrp     x8, #0xedc000
0001bcbc  mov      x11, x25
0001bcc0  fcvt     d0, s0
0001bcc4  ldr      s2, [x8, #0x610]
0001bcc8  csinc    w8, w13, wzr, gt
0001bccc  fdiv     d1, d1, d0
0001bcd0  b        #0x1bd00
0001bcd4  fmul     d3, d3, d1
0001bcd8  fcvtzs   x12, d3
0001bcdc  scvtf    d3, x12
0001bce0  fmov     d4, x9
0001bce4  subs     x8, x8, #1
0001bce8  fmaxnm   d3, d3, d4
0001bcec  fmov     d4, x10
0001bcf0  fminnm   d3, d3, d4
0001bcf4  fcvtzs   w12, d3
0001bcf8  str      w12, [x11], #4
0001bcfc  b.eq     #0x1bd1c
0001bd00  fcmp     s2, #0.0
0001bd04  ldrsw    x12, [x11]
0001bd08  b.eq     #0x1bcdc
0001bd0c  scvtf    d3, w12
0001bd10  b.le     #0x1bcd4
0001bd14  fmul     d3, d0, d3
0001bd18  b        #0x1bcd8
0001bd1c  sxtw     x8, w19
0001bd20  cmp      xzr, x8, lsr #63
0001bd24  b.ne     #0x1c130
0001bd28  adrp     x22, #0xedc000
0001bd2c  sbfiz    x8, x19, #1, #0x20
0001bd30  and      x23, x8, #0xfffffffffffffff8
0001bd34  adrp     x24, #0xedc000
0001bd38  sxtw     x21, w23
0001bd3c  stur     w13, [x29, #-4]
0001bd40  ldr      x20, [x22, #0x640]
0001bd44  cbz      x20, #0x1bd5c
0001bd48  ldr      w8, [x24, #0x648]
0001bd4c  cmp      w8, w23
0001bd50  b.ge     #0x1bd70
0001bd54  mov      x0, x20
0001bd58  bl       #0x1dae0
0001bd5c  mov      x0, x21
0001bd60  bl       #0x1dcc0
0001bd64  mov      x20, x0
0001bd68  str      w23, [x24, #0x648]
0001bd6c  str      x0, [x22, #0x640]
0001bd70  cmp      w23, #0
0001bd74  lsr      x8, x21, #3
0001bd78  cinc     w9, w23, lt
0001bd7c  cmp      w8, #1
0001bd80  asr      w1, w9, #1
0001bd84  b.lt     #0x1bddc
0001bd88  sub      w9, w8, #1
0001bd8c  cmp      w9, #3
0001bd90  b.lo     #0x1bdb8
0001bd94  sub      w10, w8, #1
0001bd98  add      x11, x25, w10, uxtw #2
0001bd9c  add      x11, x11, #4
0001bda0  cmp      x11, x20
0001bda4  b.ls     #0x1bff4
0001bda8  add      x10, x20, w10, uxtw #3
0001bdac  add      x10, x10, #8
0001bdb0  cmp      x10, x25
0001bdb4  b.ls     #0x1bff4
0001bdb8  mov      w11, wzr
0001bdbc  mov      x9, x25
0001bdc0  mov      x10, x20
0001bdc4  sub      w8, w8, w11
0001bdc8  ldr      w11, [x9], #4
0001bdcc  subs     w8, w8, #1
0001bdd0  scvtf    d0, w11
0001bdd4  str      d0, [x10], #8
0001bdd8  b.ne     #0x1bdc8
0001bddc  sxtw     x11, w1
0001bde0  adrp     x9, #0xedc000
0001bde4  adrp     x10, #0xedc000
0001bde8  adrp     x13, #0xedc000
0001bdec  adrp     x14, #0xedc000
0001bdf0  mov      x22, x25
0001bdf4  mov      x8, xzr
0001bdf8  add      x9, x9, #0x614
0001bdfc  add      x10, x10, #0x650
0001be00  lsr      x24, x11, #3
0001be04  mov      w12, #0x14
0001be08  add      x13, x13, #0x7e0
0001be0c  add      x14, x14, #0x548
0001be10  b        #0x1be20
0001be14  add      x8, x8, #1
0001be18  cmp      x8, #0xa
0001be1c  b.eq     #0x1bf38
0001be20  ldr      w11, [x9, x8, lsl #2]
0001be24  cbz      w11, #0x1be14
0001be28  add      x11, x8, x8, lsl #2
0001be2c  madd     x6, x8, x12, x14
0001be30  lsl      x11, x11, #3
0001be34  mov      x23, #0x100000000
0001be38  add      x15, x10, x11
0001be3c  add      x16, x13, x11
0001be40  add      x17, x15, #8
0001be44  add      x2, x15, #0x10
0001be48  add      x3, x15, #0x18
0001be4c  add      x4, x15, #0x20
0001be50  add      x5, x16, #8
0001be54  add      x7, x16, #0x10
0001be58  add      x21, x16, #0x18
0001be5c  add      x25, x16, #0x20
0001be60  add      x26, x6, #4
0001be64  add      x27, x6, #8
0001be68  add      x28, x6, #0xc
0001be6c  add      x30, x6, #0x10
0001be70  mov      x11, x24
0001be74  mov      x0, x20
0001be78  cbz      x11, #0x1be14
0001be7c  ldr      s0, [x6]
0001be80  sub      x11, x11, #1
0001be84  ldr      d1, [x0]
0001be88  subs     x23, x23, #1
0001be8c  ldr      s2, [x26]
0001be90  fcvt     d0, s0
0001be94  ldr      d3, [x17]
0001be98  ldr      s5, [x27]
0001be9c  str      d1, [x15]
0001bea0  fcvt     d2, s2
0001bea4  ldr      d6, [x2]
0001bea8  ldr      s7, [x28]
0001beac  fmul     d4, d1, d0
0001beb0  fcvt     d5, s5
0001beb4  ldr      d16, [x3]
0001beb8  fcvt     d7, s7
0001bebc  ldr      d17, [x4]
0001bec0  fmadd    d4, d3, d2, d4
0001bec4  fmadd    d4, d6, d5, d4
0001bec8  ldr      s6, [x30]
0001becc  fcvt     d6, s6
0001bed0  fmadd    d4, d16, d7, d4
0001bed4  fmadd    d4, d17, d6, d4
0001bed8  str      d4, [x0]
0001bedc  str      d3, [x2]
0001bee0  ldr      d3, [x5]
0001bee4  str      d1, [x17]
0001bee8  str      d16, [x4]
0001beec  str      d4, [x3]
0001bef0  ldr      d4, [x25]
0001bef4  ldr      d1, [x0, #8]
0001bef8  fmul     d0, d1, d0
0001befc  str      d1, [x16]
0001bf00  fmadd    d0, d3, d2, d0
0001bf04  ldr      d2, [x7]
0001bf08  fmadd    d0, d2, d5, d0
0001bf0c  ldr      d2, [x21]
0001bf10  fmadd    d0, d2, d7, d0
0001bf14  fmadd    d0, d4, d6, d0
0001bf18  str      d0, [x0, #8]
0001bf1c  add      x0, x0, #0x10
0001bf20  str      d3, [x7]
0001bf24  str      d1, [x5]
0001bf28  str      d2, [x25]
0001bf2c  str      d0, [x21]
0001bf30  b.ne     #0x1be78
0001bf34  b        #0x1bbf8
0001bf38  adrp     x8, #0x20000
0001bf3c  mov      x0, x20
0001bf40  ldr      w2, [x8, #0xd24]
0001bf44  bl       #0x1deb0
0001bf48  cmp      w19, #4
0001bf4c  b.lt     #0x1bfd0
0001bf50  ldur     w8, [x29, #-4]
0001bf54  adrp     x9, #0xedc000
0001bf58  cmp      w8, #1
0001bf5c  ldr      x13, [x9, #0x640]
0001bf60  csinc    w8, w8, wzr, gt
0001bf64  sub      w9, w8, #1
0001bf68  cmp      w9, #3
0001bf6c  b.lo     #0x1bf90
0001bf70  add      x10, x13, w9, uxtw #3
0001bf74  add      x10, x10, #8
0001bf78  cmp      x10, x22
0001bf7c  b.ls     #0x1c044
0001bf80  add      x10, x22, w9, uxtw #2
0001bf84  add      x10, x10, #4
0001bf88  cmp      x10, x13
0001bf8c  b.ls     #0x1c044
0001bf90  mov      w11, wzr
0001bf94  mov      x9, x22
0001bf98  mov      x10, x13
0001bf9c  mov      x12, #0xffffffc00000
0001bfa0  sub      w8, w8, w11
0001bfa4  mov      x11, #-0x3e20000000000000
0001bfa8  movk     x12, #0x41df, lsl #48
0001bfac  ldr      d0, [x10], #8
0001bfb0  fmov     d1, x11
0001bfb4  subs     w8, w8, #1
0001bfb8  fmaxnm   d0, d0, d1
0001bfbc  fmov     d1, x12
0001bfc0  fminnm   d0, d0, d1
0001bfc4  fcvtzs   w13, d0
0001bfc8  str      w13, [x9], #4
0001bfcc  b.ne     #0x1bfac
0001bfd0  mov      w0, w19
0001bfd4  ldp      x20, x19, [sp, #0x60]
0001bfd8  ldp      x22, x21, [sp, #0x50]
0001bfdc  ldp      x24, x23, [sp, #0x40]
0001bfe0  ldp      x26, x25, [sp, #0x30]
0001bfe4  ldp      x28, x27, [sp, #0x20]
0001bfe8  ldp      x29, x30, [sp, #0x10]
0001bfec  add      sp, sp, #0x70
0001bff0  ret      
0001bff4  add      x12, x9, #1
0001bff8  add      x13, x20, #0x10
0001bffc  and      x11, x12, #0x1fffffffc
0001c000  add      x14, x25, #8
0001c004  mov      x15, x11
0001c008  add      x9, x25, x11, lsl #2
0001c00c  add      x10, x20, x11, lsl #3
0001c010  ldp      d0, d1, [x14, #-8]
0001c014  add      x14, x14, #0x10
0001c018  subs     x15, x15, #4
0001c01c  sshll    v0.2d, v0.2s, #0
0001c020  sshll    v1.2d, v1.2s, #0
0001c024  scvtf    v0.2d, v0.2d
0001c028  scvtf    v1.2d, v1.2d
0001c02c  stp      q0, q1, [x13, #-0x10]
0001c030  add      x13, x13, #0x20
0001c034  b.ne     #0x1c010
0001c038  cmp      x12, x11
0001c03c  b.ne     #0x1bdc4
0001c040  b        #0x1bddc
0001c044  add      x12, x9, #1
0001c048  mov      x17, #0xffffffc00000
0001c04c  and      x11, x12, #0x1fffffffc
0001c050  mov      x16, #-0x3e20000000000000
0001c054  movk     x17, #0x41df, lsl #48
0001c058  add      x14, x22, #8
0001c05c  add      x9, x22, x11, lsl #2
0001c060  add      x10, x13, x11, lsl #3
0001c064  add      x13, x13, #0x10
0001c068  mov      x15, x11
0001c06c  dup      v0.2d, x16
0001c070  dup      v1.2d, x17
0001c074  ldp      q2, q3, [x13, #-0x10]
0001c078  add      x13, x13, #0x20
0001c07c  subs     x15, x15, #4
0001c080  fmaxnm   v2.2d, v2.2d, v0.2d
0001c084  fmaxnm   v3.2d, v3.2d, v0.2d
0001c088  fminnm   v2.2d, v2.2d, v1.2d
0001c08c  fminnm   v3.2d, v3.2d, v1.2d
0001c090  fcvtzs   v2.2d, v2.2d
0001c094  fcvtzs   v3.2d, v3.2d
0001c098  xtn      v2.2s, v2.2d
0001c09c  xtn      v3.2s, v3.2d
0001c0a0  stur     d2, [x14, #-8]
0001c0a4  str      d3, [x14], #0x10
0001c0a8  b.ne     #0x1c074
0001c0ac  cmp      x12, x11
0001c0b0  b.ne     #0x1bf9c
0001c0b4  b        #0x1bfd0
0001c0b8  cmp      w19, #0x20
0001c0bc  b.hs     #0x1c0c8
0001c0c0  mov      x9, xzr
0001c0c4  b        #0x1c100
0001c0c8  and      x9, x8, #0xffffffe0
0001c0cc  add      x10, x21, #0x10
0001c0d0  add      x11, x25, #0x10
0001c0d4  mov      x12, x9
0001c0d8  ldp      q0, q1, [x10, #-0x10]
0001c0dc  add      x10, x10, #0x20
0001c0e0  subs     x12, x12, #0x20
0001c0e4  stp      q0, q1, [x11, #-0x10]
0001c0e8  add      x11, x11, #0x20
0001c0ec  b.ne     #0x1c0d8
0001c0f0  cmp      x9, x8
0001c0f4  b.eq     #0x1bc90
0001c0f8  tst      x8, #0x18
0001c0fc  b.eq     #0x1bb58
0001c100  mov      x12, x9
0001c104  and      x9, x8, #0xfffffff8
0001c108  add      x10, x21, x12
0001c10c  add      x11, x25, x12
0001c110  sub      x12, x12, x9
0001c114  ldr      d0, [x10], #8
0001c118  adds     x12, x12, #8
0001c11c  str      d0, [x11], #8
0001c120  b.ne     #0x1c114
0001c124  cmp      x9, x8
0001c128  b.eq     #0x1bc90
0001c12c  b        #0x1bb58
0001c130  bl       #0x1db90
0001c134  stp      x29, x30, [sp, #-0x20]!
0001c138  stp      x20, x19, [sp, #0x10]
0001c13c  mov      x29, sp
0001c140  mov      w20, w1
0001c144  adrp     x1, #0x7000
0001c148  adrp     x2, #0x7000
0001c14c  adrp     x3, #0x6000
0001c150  mov      w19, w0
0001c154  add      x1, x1, #2
0001c158  add      x2, x2, #0x30a
0001c15c  add      x3, x3, #0x71e
0001c160  mov      w0, #3
0001c164  bl       #0x1dac0
0001c168  cmp      w20, #3
0001c16c  b.eq     #0x1c180
0001c170  cmp      w20, #6
0001c174  b.ne     #0x1c188
0001c178  mov      w4, #1
0001c17c  b        #0x1c194
0001c180  mov      w4, #2
0001c184  b        #0x1c194
0001c188  cmp      w20, #5
0001c18c  mov      w8, #3
0001c190  csel     w4, w8, wzr, eq
0001c194  adrp     x8, #0x1f000
0001c198  adrp     x9, #0x1f000
0001c19c  mov      w5, w19
0001c1a0  adrp     x1, #0x7000
0001c1a4  adrp     x2, #0x6000
0001c1a8  adrp     x3, #0x6000
0001c1ac  ldr      x8, [x8, #0x418]
0001c1b0  add      x1, x1, #2
0001c1b4  ldr      x9, [x9, #0x420]
0001c1b8  add      x2, x2, #0xcfd
0001c1bc  add      x3, x3, #0x71e
0001c1c0  mov      w0, #3
0001c1c4  str      w4, [x8]
0001c1c8  str      w19, [x9]
0001c1cc  ldp      x20, x19, [sp, #0x10]
0001c1d0  ldp      x29, x30, [sp], #0x20
0001c1d4  b        #0x1dac0
0001c1d8  adrp     x9, #0x1f000
0001c1dc  adrp     x10, #0x1f000
0001c1e0  mov      w8, w1
0001c1e4  mov      x1, x2
0001c1e8  mov      w2, w8
0001c1ec  ldr      x9, [x9, #0x418]
0001c1f0  ldr      x10, [x10, #0x420]
0001c1f4  ldr      w3, [x9]
0001c1f8  ldr      w4, [x10]
0001c1fc  b        #0x1ded0
0001c200  sub      sp, sp, #0x40
0001c204  stp      x29, x30, [sp, #0x10]
0001c208  add      x29, sp, #0x10
0001c20c  stp      x22, x21, [sp, #0x20]
0001c210  stp      x20, x19, [sp, #0x30]
0001c214  mov      w19, w1
0001c218  cbz      w0, #0x1c238
0001c21c  mov      w20, w0
0001c220  bl       #0x1dee0
0001c224  cmp      w20, #1
0001c228  b.ne     #0x1c2d0
0001c22c  mov      w0, wzr
0001c230  mov      w1, #3
0001c234  b        #0x1c2d8
0001c238  adrp     x8, #0xedc000
0001c23c  adrp     x22, #0xee8000
0001c240  adrp     x9, #0xedc000
0001c244  adrp     x10, #0xedc000
0001c248  str      wzr, [x8, #0x974]
0001c24c  adrp     x8, #0xedc000
0001c250  ldrb     w11, [x22, #0x994]
0001c254  str      wzr, [x9, #0x978]
0001c258  str      wzr, [x10, #0x97c]
0001c25c  adrp     x9, #0xedc000
0001c260  adrp     x10, #0xedc000
0001c264  str      wzr, [x8, #0x980]
0001c268  adrp     x8, #0xee8000
0001c26c  cmp      w11, #1
0001c270  str      wzr, [x9, #0x984]
0001c274  str      wzr, [x10, #0x988]
0001c278  strb     wzr, [x8, #0x990]
0001c27c  b.ne     #0x1c330
0001c280  adrp     x20, #0x7000
0001c284  adrp     x21, #0x7000
0001c288  add      x20, x20, #0x6d7
0001c28c  adrp     x2, #0x6000
0001c290  add      x21, x21, #0x908
0001c294  add      x2, x2, #0x88f
0001c298  mov      w0, #3
0001c29c  mov      x1, x20
0001c2a0  mov      x3, x21
0001c2a4  bl       #0x1dac0
0001c2a8  bl       #0x1df30
0001c2ac  adrp     x2, #0x7000
0001c2b0  mov      w4, w0
0001c2b4  add      x2, x2, #0x101
0001c2b8  mov      w0, #3
0001c2bc  mov      x1, x20
0001c2c0  mov      x3, x21
0001c2c4  strb     wzr, [x22, #0x994]
0001c2c8  bl       #0x1dac0
0001c2cc  b        #0x1c350
0001c2d0  mov      w0, #2
0001c2d4  mov      w1, wzr
0001c2d8  mov      w2, w19
0001c2dc  mov      w3, wzr
0001c2e0  bl       #0x1df00
0001c2e4  mov      w21, w0
0001c2e8  bl       #0x1df10
0001c2ec  mov      w22, w0
0001c2f0  bl       #0x1df20
0001c2f4  adrp     x1, #0x7000
0001c2f8  adrp     x2, #0x6000
0001c2fc  adrp     x3, #0x7000
0001c300  adrp     x8, #0x7000
0001c304  mov      w6, w0
0001c308  add      x1, x1, #0x6d7
0001c30c  add      x2, x2, #0xe34
0001c310  add      x3, x3, #0xa4c
0001c314  mov      w0, #3
0001c318  mov      w4, w21
0001c31c  mov      w5, w22
0001c320  mov      w7, w19
0001c324  add      x8, x8, #9
0001c328  str      w20, [sp, #8]
0001c32c  b        #0x1c3cc
0001c330  adrp     x1, #0x7000
0001c334  adrp     x2, #0x6000
0001c338  adrp     x3, #0x7000
0001c33c  add      x1, x1, #0x6d7
0001c340  add      x2, x2, #0x61b
0001c344  add      x3, x3, #0x908
0001c348  mov      w0, #5
0001c34c  bl       #0x1dac0
0001c350  adrp     x20, #0x7000
0001c354  adrp     x2, #0x5000
0001c358  add      x20, x20, #0x6d7
0001c35c  adrp     x3, #0x7000
0001c360  add      x2, x2, #0xf50
0001c364  add      x3, x3, #0x908
0001c368  mov      w0, #3
0001c36c  mov      x1, x20
0001c370  bl       #0x1dac0
0001c374  mov      w0, #2
0001c378  mov      w1, wzr
0001c37c  mov      w2, w19
0001c380  mov      w3, wzr
0001c384  bl       #0x1df00
0001c388  mov      w21, w0
0001c38c  bl       #0x1df10
0001c390  mov      w22, w0
0001c394  bl       #0x1df20
0001c398  adrp     x2, #0x6000
0001c39c  adrp     x3, #0x7000
0001c3a0  adrp     x8, #0x7000
0001c3a4  mov      w6, w0
0001c3a8  add      x2, x2, #0xe34
0001c3ac  add      x3, x3, #0xa4c
0001c3b0  mov      w0, #3
0001c3b4  mov      x1, x20
0001c3b8  mov      w4, w21
0001c3bc  mov      w5, w22
0001c3c0  mov      w7, w19
0001c3c4  str      wzr, [sp, #8]
0001c3c8  add      x8, x8, #0x566
0001c3cc  str      x8, [sp]
0001c3d0  bl       #0x1dac0
0001c3d4  ldp      x20, x19, [sp, #0x30]
0001c3d8  ldp      x22, x21, [sp, #0x20]
0001c3dc  ldp      x29, x30, [sp, #0x10]
0001c3e0  add      sp, sp, #0x40
0001c3e4  ret      
0001c3e8  sub      sp, sp, #0x30
0001c3ec  stp      x29, x30, [sp, #0x10]
0001c3f0  add      x29, sp, #0x10
0001c3f4  stp      x20, x19, [sp, #0x20]
0001c3f8  mov      x19, x3
0001c3fc  mov      w3, w2
0001c400  sub      w8, w2, #1
0001c404  cmp      w8, #5
0001c408  b.hi     #0x1c4cc
0001c40c  nop      
0001c410  adr      x9, #0x810b
0001c414  adr      x10, #0x1c424
0001c418  ldrb     w11, [x9, x8]
0001c41c  add      x10, x10, x11, lsl #2
0001c420  br       x10
0001c424  cmp      w3, #1
0001c428  mov      w8, #0x20
0001c42c  mov      w9, #0x10
0001c430  adrp     x3, #0xedc000
0001c434  csel     w2, w9, w8, eq
0001c438  adrp     x8, #0xedc000
0001c43c  adrp     x4, #0xedc000
0001c440  adrp     x5, #0xedc000
0001c444  adrp     x6, #0xedc000
0001c448  adrp     x7, #0xedc000
0001c44c  add      x8, x8, #0x988
0001c450  add      x3, x3, #0x990
0001c454  add      x4, x4, #0x974
0001c458  add      x5, x5, #0x978
0001c45c  add      x6, x6, #0x97c
0001c460  add      x7, x7, #0x980
0001c464  b        #0x1c5bc
0001c468  cmp      w1, #1
0001c46c  b.lt     #0x1c498
0001c470  adrp     x9, #0xedc000
0001c474  mov      w8, w1
0001c478  add      x9, x9, #0x990
0001c47c  ldrh     w10, [x0]
0001c480  subs     w8, w8, #1
0001c484  ldrb     w11, [x0, #2]
0001c488  add      x0, x0, #3
0001c48c  bfi      w10, w11, #0x10, #8
0001c490  str      w10, [x9], #4
0001c494  b.ne     #0x1c47c
0001c498  adrp     x8, #0xedc000
0001c49c  adrp     x0, #0xedc000
0001c4a0  adrp     x4, #0xedc000
0001c4a4  adrp     x5, #0xedc000
0001c4a8  adrp     x6, #0xedc000
0001c4ac  adrp     x7, #0xedc000
0001c4b0  add      x8, x8, #0x988
0001c4b4  add      x0, x0, #0x990
0001c4b8  add      x4, x4, #0x974
0001c4bc  add      x5, x5, #0x978
0001c4c0  add      x6, x6, #0x97c
0001c4c4  add      x7, x7, #0x980
0001c4c8  b        #0x1c5b4
0001c4cc  adrp     x1, #0x6000
0001c4d0  adrp     x2, #0x6000
0001c4d4  add      x1, x1, #0xf96
0001c4d8  add      x2, x2, #0xe1d
0001c4dc  mov      w0, #6
0001c4e0  bl       #0x1dac0
0001c4e4  mov      w20, #-1
0001c4e8  b        #0x1c5f8
0001c4ec  asr      w8, w1, #2
0001c4f0  cmp      w1, #4
0001c4f4  b.lt     #0x1c578
0001c4f8  cmp      w8, #1
0001c4fc  csinc    w9, w8, wzr, gt
0001c500  cmp      w9, #8
0001c504  b.hs     #0x1c510
0001c508  mov      x10, xzr
0001c50c  b        #0x1c54c
0001c510  and      x10, x9, #0x7ffffff8
0001c514  adrp     x13, #0xedc000
0001c518  add      x11, x0, #0x10
0001c51c  mov      x12, x10
0001c520  add      x13, x13, #0x9a0
0001c524  ldp      q0, q1, [x11, #-0x10]
0001c528  add      x11, x11, #0x20
0001c52c  subs     x12, x12, #8
0001c530  fcvtzs   v0.4s, v0.4s, #0x1f
0001c534  fcvtzs   v1.4s, v1.4s, #0x1f
0001c538  stp      q0, q1, [x13, #-0x10]
0001c53c  add      x13, x13, #0x20
0001c540  b.ne     #0x1c524
0001c544  cmp      x10, x9
0001c548  b.eq     #0x1c578
0001c54c  adrp     x11, #0xedc000
0001c550  lsl      x12, x10, #2
0001c554  add      x11, x11, #0x990
0001c558  sub      x9, x9, x10
0001c55c  add      x11, x11, x12
0001c560  add      x12, x0, x12
0001c564  ldr      s0, [x12], #4
0001c568  subs     x9, x9, #1
0001c56c  fcvtzs   w10, s0, #0x1f
0001c570  str      w10, [x11], #4
0001c574  b.ne     #0x1c564
0001c578  sbfiz    x1, x8, #2, #0x20
0001c57c  cmp      x1, x1
0001c580  b.ne     #0x1c60c
0001c584  adrp     x8, #0xedc000
0001c588  adrp     x0, #0xedc000
0001c58c  adrp     x4, #0xedc000
0001c590  adrp     x5, #0xedc000
0001c594  adrp     x6, #0xedc000
0001c598  adrp     x7, #0xedc000
0001c59c  add      x8, x8, #0x988
0001c5a0  add      x0, x0, #0x990
0001c5a4  add      x4, x4, #0x974
0001c5a8  add      x5, x5, #0x978
0001c5ac  add      x6, x6, #0x97c
0001c5b0  add      x7, x7, #0x980
0001c5b4  mov      w2, #0x20
0001c5b8  mov      x3, x0
0001c5bc  adrp     x9, #0xedc000
0001c5c0  add      x9, x9, #0x984
0001c5c4  stp      x9, x8, [sp]
0001c5c8  bl       #0x1def0
0001c5cc  mov      w20, w0
0001c5d0  cmp      w0, #1
0001c5d4  b.lt     #0x1c5f8
0001c5d8  cmp      w20, #0xc, lsl #12
0001c5dc  mov      w8, #0xc000
0001c5e0  csel     w20, w20, w8, lo
0001c5e4  adrp     x1, #0xedc000
0001c5e8  add      x1, x1, #0x990
0001c5ec  mov      x0, x19
0001c5f0  mov      x2, x20
0001c5f4  bl       #0x1e040
0001c5f8  mov      w0, w20
0001c5fc  ldp      x20, x19, [sp, #0x20]
0001c600  ldp      x29, x30, [sp, #0x10]
0001c604  add      sp, sp, #0x30
0001c608  ret      
0001c60c  bl       #0x1db90
0001c610  sub      sp, sp, #0x30
0001c614  stp      x29, x30, [sp, #0x20]
0001c618  add      x29, sp, #0x20
0001c61c  adrp     x8, #0xedc000
0001c620  adrp     x9, #0xedc000
0001c624  adrp     x15, #0xed9000
0001c628  ldr      w10, [x8, #0x974]
0001c62c  str      w10, [x0]
0001c630  adrp     x10, #0xedc000
0001c634  ldr      w11, [x9, #0x978]
0001c638  str      w11, [x1]
0001c63c  adrp     x11, #0xedc000
0001c640  ldr      w12, [x10, #0x97c]
0001c644  str      w12, [x2]
0001c648  adrp     x12, #0xedc000
0001c64c  ldr      w13, [x11, #0x980]
0001c650  str      w13, [x3]
0001c654  adrp     x13, #0xedc000
0001c658  ldr      w14, [x12, #0x984]
0001c65c  str      w14, [x4]
0001c660  ldr      w14, [x13, #0x988]
0001c664  str      w14, [x5]
0001c668  ldrb     w14, [x15, #0x42c]
0001c66c  cbz      w14, #0x1c6b8
0001c670  adrp     x1, #0x6000
0001c674  adrp     x2, #0x7000
0001c678  adrp     x3, #0x6000
0001c67c  ldr      w4, [x8, #0x974]
0001c680  ldr      w5, [x9, #0x978]
0001c684  add      x1, x1, #0xf96
0001c688  ldr      w6, [x10, #0x97c]
0001c68c  mov      w10, #1
0001c690  ldr      w7, [x11, #0x980]
0001c694  add      x2, x2, #0xd8c
0001c698  ldr      w8, [x12, #0x984]
0001c69c  add      x3, x3, #0xc8
0001c6a0  ldr      w9, [x13, #0x988]
0001c6a4  mov      w0, #3
0001c6a8  str      w10, [sp, #0x10]
0001c6ac  str      w8, [sp]
0001c6b0  str      w9, [sp, #8]
0001c6b4  bl       #0x1dac0
0001c6b8  ldp      x29, x30, [sp, #0x20]
0001c6bc  add      sp, sp, #0x30
0001c6c0  ret      
0001c6c4  mov      w8, #0x200
0001c6c8  cmp      w0, #1
0001c6cc  mov      w9, #0x100
0001c6d0  csel     w0, w9, w8, eq
0001c6d4  ret      
0001c6d8  sub      sp, sp, #0x40
0001c6dc  stp      x29, x30, [sp, #0x10]
0001c6e0  add      x29, sp, #0x10
0001c6e4  stp      x22, x21, [sp, #0x20]
0001c6e8  stp      x20, x19, [sp, #0x30]
0001c6ec  mov      w19, w1
0001c6f0  mov      w20, w0
0001c6f4  cmp      w0, #1
0001c6f8  b.ne     #0x1c708
0001c6fc  mov      w0, wzr
0001c700  mov      w1, #3
0001c704  b        #0x1c710
0001c708  mov      w0, #2
0001c70c  mov      w1, wzr
0001c710  mov      w2, w19
0001c714  mov      w3, wzr
0001c718  bl       #0x1df00
0001c71c  mov      w21, w0
0001c720  bl       #0x1df10
0001c724  mov      w22, w0
0001c728  bl       #0x1df20
0001c72c  adrp     x8, #0x7000
0001c730  adrp     x9, #0x7000
0001c734  cmp      w20, #0
0001c738  add      x8, x8, #9
0001c73c  add      x9, x9, #0x566
0001c740  adrp     x1, #0x7000
0001c744  adrp     x2, #0x6000
0001c748  adrp     x3, #0x7000
0001c74c  mov      w6, w0
0001c750  csel     x8, x9, x8, eq
0001c754  add      x1, x1, #0x6d7
0001c758  add      x2, x2, #0xe34
0001c75c  add      x3, x3, #0xa4c
0001c760  mov      w0, #3
0001c764  mov      w4, w21
0001c768  mov      w5, w22
0001c76c  mov      w7, w19
0001c770  str      w20, [sp, #8]
0001c774  str      x8, [sp]
0001c778  bl       #0x1dac0
0001c77c  mov      w0, w21
0001c780  ldp      x20, x19, [sp, #0x30]
0001c784  ldp      x22, x21, [sp, #0x20]
0001c788  ldp      x29, x30, [sp, #0x10]
0001c78c  add      sp, sp, #0x40
0001c790  ret      
0001c794  stp      x29, x30, [sp, #-0x30]!
0001c798  str      x21, [sp, #0x10]
0001c79c  mov      x29, sp
0001c7a0  stp      x20, x19, [sp, #0x20]
0001c7a4  cmp      w0, #1
0001c7a8  b.eq     #0x1c7b4
0001c7ac  adrp     x8, #0xee8000
0001c7b0  strb     wzr, [x8, #0x990]
0001c7b4  adrp     x21, #0xee8000
0001c7b8  ldrb     w8, [x21, #0x994]
0001c7bc  cmp      w8, #1
0001c7c0  b.ne     #0x1c814
0001c7c4  adrp     x19, #0x7000
0001c7c8  adrp     x20, #0x7000
0001c7cc  add      x19, x19, #0x6d7
0001c7d0  adrp     x2, #0x6000
0001c7d4  add      x20, x20, #0x908
0001c7d8  add      x2, x2, #0x88f
0001c7dc  mov      w0, #3
0001c7e0  mov      x1, x19
0001c7e4  mov      x3, x20
0001c7e8  bl       #0x1dac0
0001c7ec  bl       #0x1df30
0001c7f0  adrp     x2, #0x7000
0001c7f4  mov      w4, w0
0001c7f8  add      x2, x2, #0x101
0001c7fc  mov      w0, #3
0001c800  mov      x1, x19
0001c804  mov      x3, x20
0001c808  strb     wzr, [x21, #0x994]
0001c80c  bl       #0x1dac0
0001c810  b        #0x1c834
0001c814  adrp     x1, #0x7000
0001c818  adrp     x2, #0x6000
0001c81c  adrp     x3, #0x7000
0001c820  add      x1, x1, #0x6d7
0001c824  add      x2, x2, #0x61b
0001c828  add      x3, x3, #0x908
0001c82c  mov      w0, #5
0001c830  bl       #0x1dac0
0001c834  ldp      x20, x19, [sp, #0x20]
0001c838  adrp     x1, #0x7000
0001c83c  adrp     x2, #0x5000
0001c840  ldr      x21, [sp, #0x10]
0001c844  adrp     x3, #0x7000
0001c848  add      x1, x1, #0x6d7
0001c84c  add      x2, x2, #0xf50
0001c850  add      x3, x3, #0x908
0001c854  mov      w0, #3
0001c858  ldp      x29, x30, [sp], #0x30
0001c85c  b        #0x1dac0
0001c860  sub      sp, sp, #0x60
0001c864  stp      x29, x30, [sp, #0x10]
0001c868  add      x29, sp, #0x10
0001c86c  stp      x26, x25, [sp, #0x20]
0001c870  stp      x24, x23, [sp, #0x30]
0001c874  stp      x22, x21, [sp, #0x40]
0001c878  stp      x20, x19, [sp, #0x50]
0001c87c  cmp      w1, #1
0001c880  b.lt     #0x1ca94
0001c884  add      w8, w2, #7
0001c888  cmp      w2, #0
0001c88c  csel     w8, w8, w2, lt
0001c890  mov      x19, x7
0001c894  asr      w8, w8, #3
0001c898  mov      x22, x6
0001c89c  mov      x20, x5
0001c8a0  mov      x21, x4
0001c8a4  sdiv     w1, w1, w8
0001c8a8  mov      x23, x3
0001c8ac  mov      w3, w2
0001c8b0  cmp      w2, #0x20
0001c8b4  b.eq     #0x1c920
0001c8b8  cmp      w3, #0x18
0001c8bc  b.eq     #0x1c920
0001c8c0  cmp      w3, #0x10
0001c8c4  b.ne     #0x1c990
0001c8c8  cmp      w1, #1
0001c8cc  b.lt     #0x1c9dc
0001c8d0  adrp     x8, #0xee8000
0001c8d4  cmp      w1, #8
0001c8d8  add      x8, x8, #0x998
0001c8dc  b.lo     #0x1c8f8
0001c8e0  add      x9, x0, x1, lsl #1
0001c8e4  cmp      x9, x8
0001c8e8  b.ls     #0x1cab4
0001c8ec  add      x9, x8, x1, lsl #2
0001c8f0  cmp      x9, x0
0001c8f4  b.ls     #0x1cab4
0001c8f8  mov      x9, xzr
0001c8fc  add      x8, x8, x9, lsl #2
0001c900  add      x10, x0, x9, lsl #1
0001c904  sub      x9, x1, x9
0001c908  ldrsh    w11, [x10], #2
0001c90c  subs     x9, x9, #1
0001c910  lsl      w11, w11, #8
0001c914  str      w11, [x8], #4
0001c918  b.ne     #0x1c908
0001c91c  b        #0x1c9dc
0001c920  cmp      w1, #1
0001c924  b.lt     #0x1c9dc
0001c928  cmp      w1, #8
0001c92c  b.lo     #0x1c9ac
0001c930  lsl      x8, x1, #2
0001c934  adrp     x9, #0xee8000
0001c938  add      x9, x9, #0x998
0001c93c  add      x10, x0, x8
0001c940  add      x8, x9, x8
0001c944  cmp      x10, x9
0001c948  ccmp     x8, x0, #0, hi
0001c94c  b.hi     #0x1c9ac
0001c950  and      x8, x1, #0xfffffff8
0001c954  adrp     x11, #0xee8000
0001c958  add      x9, x0, #0x10
0001c95c  mov      x10, x8
0001c960  add      x11, x11, #0x9a8
0001c964  ldp      q0, q1, [x9, #-0x10]
0001c968  add      x9, x9, #0x20
0001c96c  subs     x10, x10, #8
0001c970  sshr     v0.4s, v0.4s, #8
0001c974  sshr     v1.4s, v1.4s, #8
0001c978  stp      q0, q1, [x11, #-0x10]
0001c97c  add      x11, x11, #0x20
0001c980  b.ne     #0x1c964
0001c984  cmp      x8, x1
0001c988  b.ne     #0x1c9b0
0001c98c  b        #0x1c9dc
0001c990  adrp     x1, #0x7000
0001c994  adrp     x2, #0x7000
0001c998  add      x1, x1, #0x6d7
0001c99c  add      x2, x2, #0x4a5
0001c9a0  mov      w0, #6
0001c9a4  bl       #0x1dac0
0001c9a8  b        #0x1ca94
0001c9ac  mov      x8, xzr
0001c9b0  adrp     x9, #0xee8000
0001c9b4  lsl      x10, x8, #2
0001c9b8  add      x9, x9, #0x998
0001c9bc  sub      x8, x1, x8
0001c9c0  add      x9, x9, x10
0001c9c4  add      x10, x0, x10
0001c9c8  ldr      w11, [x10], #4
0001c9cc  subs     x8, x8, #1
0001c9d0  asr      w11, w11, #8
0001c9d4  str      w11, [x9], #4
0001c9d8  b.ne     #0x1c9c8
0001c9dc  adrp     x0, #0xee8000
0001c9e0  add      x0, x0, #0x998
0001c9e4  bl       #0x1df40
0001c9e8  cmp      w0, #0
0001c9ec  b.le     #0x1ca88
0001c9f0  ldp      x26, x25, [x29, #0x50]
0001c9f4  mov      w1, w0
0001c9f8  mov      x0, x23
0001c9fc  bl       #0x1df50
0001ca00  adrp     x8, #0xee8000
0001ca04  mov      w9, #1
0001ca08  mov      w23, w0
0001ca0c  strb     w9, [x8, #0x994]
0001ca10  bl       #0x1df60
0001ca14  mov      w24, w0
0001ca18  str      w0, [x21]
0001ca1c  bl       #0x1df70
0001ca20  str      w0, [x20]
0001ca24  bl       #0x1df80
0001ca28  str      w0, [x19]
0001ca2c  bl       #0x1df90
0001ca30  str      w0, [x26]
0001ca34  bl       #0x1dfa0
0001ca38  adrp     x8, #0xee8000
0001ca3c  str      w0, [x25]
0001ca40  and      w10, w24, #0xfffffffe
0001ca44  ldrb     w9, [x8, #0x990]
0001ca48  cmp      w9, #0
0001ca4c  cset     w11, eq
0001ca50  cmp      w10, #2
0001ca54  cset     w10, eq
0001ca58  and      w10, w11, w10
0001ca5c  adrp     x11, #0xed9000
0001ca60  orr      w9, w9, w10
0001ca64  str      w10, [x22]
0001ca68  ldrb     w10, [x11, #0x42c]
0001ca6c  strb     w9, [x8, #0x990]
0001ca70  cbnz     w10, #0x1caf4
0001ca74  sxtw     x8, w23
0001ca78  cmp      xzr, x8, lsr #62
0001ca7c  b.ne     #0x1cb54
0001ca80  sbfiz    x0, x23, #2, #0x20
0001ca84  b        #0x1ca98
0001ca88  adrp     x8, #0xed9000
0001ca8c  ldrb     w8, [x8, #0x42c]
0001ca90  cbnz     w8, #0x1cb30
0001ca94  mov      w0, #-1
0001ca98  ldp      x20, x19, [sp, #0x50]
0001ca9c  ldp      x22, x21, [sp, #0x40]
0001caa0  ldp      x24, x23, [sp, #0x30]
0001caa4  ldp      x26, x25, [sp, #0x20]
0001caa8  ldp      x29, x30, [sp, #0x10]
0001caac  add      sp, sp, #0x60
0001cab0  ret      
0001cab4  and      x9, x1, #0xfffffff8
0001cab8  adrp     x12, #0xee8000
0001cabc  add      x10, x0, #8
0001cac0  mov      x11, x9
0001cac4  add      x12, x12, #0x9a8
0001cac8  ldp      d0, d1, [x10, #-8]
0001cacc  add      x10, x10, #0x10
0001cad0  subs     x11, x11, #8
0001cad4  sshll    v0.4s, v0.4h, #8
0001cad8  sshll    v1.4s, v1.4h, #8
0001cadc  stp      q0, q1, [x12, #-0x10]
0001cae0  add      x12, x12, #0x20
0001cae4  b.ne     #0x1cac8
0001cae8  cmp      x9, x1
0001caec  b.eq     #0x1c9dc
0001caf0  b        #0x1c8fc
0001caf4  adrp     x1, #0x7000
0001caf8  adrp     x2, #0x6000
0001cafc  adrp     x3, #0x7000
0001cb00  ldr      w4, [x21]
0001cb04  ldr      w5, [x20]
0001cb08  add      x1, x1, #0x6d7
0001cb0c  ldr      w6, [x19]
0001cb10  add      x2, x2, #0x9bd
0001cb14  ldr      w7, [x26]
0001cb18  add      x3, x3, #0x314
0001cb1c  ldr      w8, [x25]
0001cb20  mov      w0, #4
0001cb24  str      w8, [sp]
0001cb28  bl       #0x1dac0
0001cb2c  b        #0x1ca74
0001cb30  adrp     x1, #0x7000
0001cb34  adrp     x2, #0x7000
0001cb38  adrp     x3, #0x7000
0001cb3c  add      x1, x1, #0x6d7
0001cb40  add      x2, x2, #0xa5d
0001cb44  add      x3, x3, #0x314
0001cb48  mov      w0, #5
0001cb4c  bl       #0x1dac0
0001cb50  b        #0x1ca94
0001cb54  bl       #0x1db90
0001cb58  stp      x29, x30, [sp, #-0x10]!
0001cb5c  mov      x29, sp
0001cb60  mov      w8, #-1
0001cb64  cbz      x0, #0x1cce0
0001cb68  cmp      w1, #1
0001cb6c  b.lt     #0x1cce0
0001cb70  and      w9, w1, #7
0001cb74  cbnz     w9, #0x1cce0
0001cb78  mov      w8, #0xf360
0001cb7c  cmp      w2, #0
0001cb80  movk     w8, #0x7fc8, lsl #16
0001cb84  csel     w8, w8, w2, eq
0001cb88  cmp      w1, #8
0001cb8c  b.lo     #0x1ccdc
0001cb90  lsr      w9, w1, #3
0001cb94  mov      w11, #0x10000000
0001cb98  sub      w10, w9, #1
0001cb9c  sxtw     x8, w8
0001cba0  cmp      w10, w11
0001cba4  csel     w10, w10, w11, lo
0001cba8  cmp      w10, #4
0001cbac  b.hs     #0x1cbb8
0001cbb0  mov      w10, wzr
0001cbb4  b        #0x1cc8c
0001cbb8  add      w10, w10, #1
0001cbbc  mov      w13, #4
0001cbc0  and      w12, w10, #3
0001cbc4  tst      w10, #3
0001cbc8  csel     w12, w13, w12, eq
0001cbcc  mov      w11, wzr
0001cbd0  sub      w10, w10, w12
0001cbd4  movi     v0.2d, #0xffffffffffffffff
0001cbd8  mov      w12, w10
0001cbdc  add      x13, x0, w11, sxtw
0001cbe0  add      w11, w11, #0x20
0001cbe4  subs     w12, w12, #4
0001cbe8  ld2      {v1.4s, v2.4s}, [x13]
0001cbec  sshll    v4.2d, v1.2s, #0
0001cbf0  sshll    v5.2d, v2.2s, #0
0001cbf4  sshll2   v3.2d, v1.4s, #0
0001cbf8  sshll2   v6.2d, v2.4s, #0
0001cbfc  cmgt     v7.4s, v1.4s, v0.4s
0001cc00  fmov     x16, d4
0001cc04  mov      x15, v4.d[1]
0001cc08  fmov     x14, d3
0001cc0c  fmov     x2, d5
0001cc10  mul      x16, x8, x16
0001cc14  fmov     x4, d6
0001cc18  mov      x17, v5.d[1]
0001cc1c  mul      x14, x8, x14
0001cc20  mov      x3, v3.d[1]
0001cc24  mul      x15, x8, x15
0001cc28  mul      x2, x8, x2
0001cc2c  fmov     d3, x16
0001cc30  mul      x16, x8, x4
0001cc34  mov      x5, v6.d[1]
0001cc38  fmov     d4, x14
0001cc3c  mul      x14, x8, x17
0001cc40  mul      x17, x8, x3
0001cc44  fmov     d5, x2
0001cc48  mov      v3.d[1], x15
0001cc4c  fmov     d6, x16
0001cc50  mul      x15, x8, x5
0001cc54  mov      v5.d[1], x14
0001cc58  mov      v4.d[1], x17
0001cc5c  shrn     v3.2s, v3.2d, #0x1f
0001cc60  mov      v6.d[1], x15
0001cc64  shrn     v5.2s, v5.2d, #0x1f
0001cc68  shrn2    v3.4s, v4.2d, #0x1f
0001cc6c  cmgt     v4.4s, v2.4s, v0.4s
0001cc70  shrn2    v5.4s, v6.2d, #0x1f
0001cc74  mov      v6.16b, v7.16b
0001cc78  mov      v7.16b, v4.16b
0001cc7c  bsl      v6.16b, v3.16b, v1.16b
0001cc80  bsl      v7.16b, v5.16b, v2.16b
0001cc84  st2      {v6.4s, v7.4s}, [x13]
0001cc88  b.ne     #0x1cbdc
0001cc8c  mov      w12, #-0x10000000
0001cc90  lsl      w11, w10, #3
0001cc94  add      w12, w10, w12
0001cc98  sub      w9, w9, w10
0001cc9c  cbz      w12, #0x1ccec
0001cca0  add      x10, x0, w11, sxtw
0001cca4  add      w11, w11, #8
0001cca8  add      w12, w12, #1
0001ccac  ldpsw    x13, x14, [x10]
0001ccb0  mul      x15, x13, x8
0001ccb4  cmp      w13, #0
0001ccb8  mul      x16, x14, x8
0001ccbc  lsr      x15, x15, #0x1f
0001ccc0  csel     w13, w15, w13, ge
0001ccc4  lsr      x15, x16, #0x1f
0001ccc8  cmp      w14, #0
0001cccc  csel     w14, w15, w14, ge
0001ccd0  subs     w9, w9, #1
0001ccd4  stp      w13, w14, [x10]
0001ccd8  b.ne     #0x1cc9c
0001ccdc  mov      w8, w1
0001cce0  mov      w0, w8
0001cce4  ldp      x29, x30, [sp], #0x10
0001cce8  ret      
0001ccec  bl       #0x1db90
0001ccf0  b        #0xeef8
0001ccf4  udf      #0
0001ccf8  udf      #0
0001ccfc  udf      #0
0001cd00  b        #0x10f4c
0001cd04  udf      #0
0001cd08  udf      #0
0001cd0c  udf      #0
0001cd10  b        #0x11038
0001cd14  udf      #0
0001cd18  udf      #0
0001cd1c  udf      #0
0001cd20  b        #0x112a0
0001cd24  udf      #0
0001cd28  udf      #0
0001cd2c  udf      #0
0001cd30  b        #0x113bc
0001cd34  udf      #0
0001cd38  udf      #0
0001cd3c  udf      #0
0001cd40  b        #0x114fc
0001cd44  udf      #0
0001cd48  udf      #0
0001cd4c  udf      #0
0001cd50  b        #0x1165c
0001cd54  udf      #0
0001cd58  udf      #0
0001cd5c  udf      #0
0001cd60  b        #0x115d4
0001cd64  b        #0x11668
0001cd68  udf      #0
0001cd6c  udf      #0
0001cd70  b        #0x11670
0001cd74  udf      #0
0001cd78  udf      #0
0001cd7c  udf      #0
0001cd80  b        #0x11f38
0001cd84  udf      #0
0001cd88  udf      #0
0001cd8c  udf      #0
0001cd90  b        #0x127a0
0001cd94  udf      #0
0001cd98  udf      #0
0001cd9c  udf      #0
0001cda0  b        #0x13b10
0001cda4  udf      #0
0001cda8  udf      #0
0001cdac  udf      #0
0001cdb0  b        #0x13e70
0001cdb4  udf      #0
0001cdb8  udf      #0
0001cdbc  udf      #0
0001cdc0  b        #0x13fc8
0001cdc4  udf      #0
0001cdc8  udf      #0
0001cdcc  udf      #0
0001cdd0  b        #0x140f8
0001cdd4  udf      #0
0001cdd8  udf      #0
0001cddc  udf      #0
0001cde0  b        #0x1442c
0001cde4  udf      #0
0001cde8  udf      #0
0001cdec  udf      #0
0001cdf0  b        #0x1168c
0001cdf4  b        #0x14110
0001cdf8  b        #0x14110
0001cdfc  udf      #0
0001ce00  b        #0x14204
0001ce04  b        #0x14e54
0001ce08  udf      #0
0001ce0c  udf      #0
0001ce10  b        #0x14e60
0001ce14  udf      #0
0001ce18  udf      #0
0001ce1c  udf      #0
0001ce20  b        #0x14ac8
0001ce24  b        #0x14ac8
0001ce28  udf      #0
0001ce2c  udf      #0
0001ce30  b        #0x14c6c
0001ce34  b        #0x14c6c
0001ce38  udf      #0
0001ce3c  udf      #0
0001ce40  b        #0x14e04
0001ce44  b        #0x14e04
0001ce48  udf      #0
0001ce4c  udf      #0
0001ce50  b        #0x14fe8
0001ce54  b        #0x15010
0001ce58  b        #0x15144
0001ce5c  b        #0x151c8
0001ce60  b        #0x153a0
0001ce64  udf      #0
0001ce68  udf      #0
0001ce6c  udf      #0
0001ce70  b        #0x15468
0001ce74  udf      #0
0001ce78  udf      #0
0001ce7c  udf      #0
0001ce80  b        #0x157bc
0001ce84  udf      #0
0001ce88  udf      #0
0001ce8c  udf      #0
0001ce90  b        #0x157cc
0001ce94  udf      #0
0001ce98  udf      #0
0001ce9c  udf      #0
0001cea0  b        #0x157dc
0001cea4  udf      #0
0001cea8  udf      #0
0001ceac  udf      #0
0001ceb0  b        #0x157ec
0001ceb4  udf      #0
0001ceb8  udf      #0
0001cebc  udf      #0
0001cec0  b        #0x158a0
0001cec4  udf      #0
0001cec8  udf      #0
0001cecc  udf      #0
0001ced0  b        #0x15990
0001ced4  udf      #0
0001ced8  udf      #0
0001cedc  udf      #0
0001cee0  b        #0x159e4
0001cee4  udf      #0
0001cee8  udf      #0
0001ceec  udf      #0
0001cef0  b        #0x15a34
0001cef4  b        #0x15a94
0001cef8  udf      #0
0001cefc  udf      #0
0001cf00  b        #0x15a44
0001cf04  b        #0x15aa4
0001cf08  udf      #0
0001cf0c  udf      #0
0001cf10  b        #0x15af4
0001cf14  udf      #0
0001cf18  udf      #0
0001cf1c  udf      #0
0001cf20  b        #0x15b18
0001cf24  udf      #0
0001cf28  udf      #0
0001cf2c  udf      #0
0001cf30  b        #0x15d2c
0001cf34  b        #0x15d4c
0001cf38  udf      #0
0001cf3c  udf      #0
0001cf40  b        #0x15d3c
0001cf44  b        #0x15d5c
0001cf48  udf      #0
0001cf4c  udf      #0
0001cf50  b        #0x1583c
0001cf54  b        #0x1585c
0001cf58  b        #0x164d8
0001cf5c  udf      #0
0001cf60  b        #0x1584c
0001cf64  b        #0x1586c
0001cf68  b        #0x164e8
0001cf6c  udf      #0
0001cf70  b        #0x157fc
0001cf74  b        #0x1581c
0001cf78  b        #0x164f8
0001cf7c  udf      #0
0001cf80  b        #0x1580c
0001cf84  b        #0x1582c
0001cf88  b        #0x16508
0001cf8c  udf      #0
0001cf90  b        #0x16588
0001cf94  udf      #0
0001cf98  udf      #0
0001cf9c  udf      #0
0001cfa0  b        #0x17968
0001cfa4  udf      #0
0001cfa8  udf      #0
0001cfac  udf      #0
0001cfb0  b        #0x17ac8
0001cfb4  udf      #0
0001cfb8  udf      #0
0001cfbc  udf      #0
0001cfc0  b        #0x17c50
0001cfc4  udf      #0
0001cfc8  udf      #0
0001cfcc  udf      #0
0001cfd0  b        #0x140e0
0001cfd4  b        #0x14aec
0001cfd8  b        #0x14b78
0001cfdc  b        #0x14aec
0001cfe0  b        #0x14b78
0001cfe4  b        #0x15d6c
0001cfe8  b        #0x15db8
0001cfec  b        #0x16528
0001cff0  b        #0x16550
0001cff4  b        #0x1728c
0001cff8  b        #0x1741c
0001cffc  b        #0x178ec
0001d000  b        #0x17ffc
0001d004  b        #0x180f8
0001d008  b        #0x18460
0001d00c  b        #0x18620
0001d010  b        #0x1869c
0001d014  b        #0x187c0
0001d018  b        #0x14aec
0001d01c  b        #0x14b78
0001d020  b        #0x13dfc
0001d024  b        #0x13e34
0001d028  b        #0x14bf8
0001d02c  b        #0x14bf8
0001d030  b        #0x15a64
0001d034  b        #0x15a84
0001d038  b        #0x15ac4
0001d03c  b        #0x15ae4
0001d040  b        #0x15fdc
0001d044  b        #0x163e8
0001d048  b        #0x163e8
0001d04c  b        #0x163f8
0001d050  b        #0x16418
0001d054  b        #0x16438
0001d058  b        #0x16458
0001d05c  b        #0x16478
0001d060  b        #0x16498
0001d064  b        #0x164b8
0001d068  b        #0x16568
0001d06c  b        #0x168d0
0001d070  b        #0x168f0
0001d074  b        #0x16910
0001d078  b        #0x170cc
0001d07c  b        #0x171a4
0001d080  b        #0x17218
0001d084  b        #0x17308
0001d088  b        #0x1737c
0001d08c  b        #0x174d4
0001d090  b        #0x17878
0001d094  b        #0x17f88
0001d098  b        #0x183ec
0001d09c  b        #0x18538
0001d0a0  b        #0x185ac
0001d0a4  b        #0x14bf8
0001d0a8  b        #0x1884c
0001d0ac  udf      #0
0001d0b0  b        #0x188c0
0001d0b4  b        #0x1894c
0001d0b8  udf      #0
0001d0bc  udf      #0
0001d0c0  b        #0x17548
0001d0c4  b        #0x177ac
0001d0c8  b        #0x17e2c
0001d0cc  b        #0x189d8
0001d0d0  b        #0x18a34
0001d0d4  udf      #0
0001d0d8  udf      #0
0001d0dc  udf      #0
0001d0e0  b        #0x18c64
0001d0e4  udf      #0
0001d0e8  udf      #0
0001d0ec  udf      #0
0001d0f0  b        #0x155d4
0001d0f4  b        #0x169ec
0001d0f8  b        #0x16a5c
0001d0fc  b        #0x18dcc
0001d100  b        #0x18dd8
0001d104  b        #0x18de4
0001d108  b        #0x18df0
0001d10c  b        #0x18dfc
0001d110  b        #0x13a5c
0001d114  b        #0x152f8
0001d118  b        #0x1535c
0001d11c  b        #0x179b4
0001d120  b        #0x18e08
0001d124  udf      #0
0001d128  udf      #0
0001d12c  udf      #0
0001d130  b        #0x1906c
0001d134  udf      #0
0001d138  udf      #0
0001d13c  udf      #0
0001d140  b        #0x19d90
0001d144  udf      #0
0001d148  udf      #0
0001d14c  udf      #0
0001d150  b        #0x10db4
0001d154  b        #0x10de4
0001d158  b        #0x10e14
0001d15c  b        #0x111f4
0001d160  b        #0x11ed0
0001d164  b        #0x12580
0001d168  b        #0x13a14
0001d16c  b        #0x143d4
0001d170  b        #0x143d4
0001d174  b        #0x15b5c
0001d178  b        #0x16168
0001d17c  b        #0x19a3c
0001d180  b        #0x1a970
0001d184  udf      #0
0001d188  udf      #0
0001d18c  udf      #0
0001d190  b        #0x1ab78
0001d194  udf      #0
0001d198  udf      #0
0001d19c  udf      #0
0001d1a0  b        #0x1572c
0001d1a4  b        #0x1574c
0001d1a8  b        #0x1576c
0001d1ac  b        #0x1578c
0001d1b0  b        #0x157ac
0001d1b4  b        #0x158b0
0001d1b8  b        #0x158c0
0001d1bc  b        #0x158e0
0001d1c0  b        #0x15900
0001d1c4  b        #0x15920
0001d1c8  b        #0x15940
0001d1cc  b        #0x15960
0001d1d0  b        #0x15980
0001d1d4  b        #0x159f4
0001d1d8  b        #0x15a04
0001d1dc  b        #0x15a24
0001d1e0  b        #0x16b18
0001d1e4  b        #0x16d48
0001d1e8  b        #0x16edc
0001d1ec  b        #0x18184
0001d1f0  b        #0x1b460
0001d1f4  udf      #0
0001d1f8  udf      #0
0001d1fc  udf      #0
0001d200  b        #0x1b4b0
0001d204  udf      #0
0001d208  udf      #0
0001d20c  udf      #0
0001d210  b        #0x14d60
0001d214  b        #0x14f44
0001d218  b        #0x1b83c
0001d21c  udf      #0
0001d220  b        #0x1b8bc
0001d224  udf      #0
0001d228  udf      #0
0001d22c  udf      #0
0001d230  b        #0x1b94c
0001d234  udf      #0
0001d238  udf      #0
0001d23c  udf      #0
0001d240  b        #0x1c134
0001d244  udf      #0
0001d248  udf      #0
0001d24c  udf      #0
0001d250  b        #0x1c1d8
0001d254  udf      #0
0001d258  udf      #0
0001d25c  udf      #0
0001d260  b        #0x153c4
0001d264  b        #0x1587c
0001d268  b        #0x1a988
0001d26c  b        #0x1c200
0001d270  b        #0x1c3e8
0001d274  udf      #0
0001d278  udf      #0
0001d27c  udf      #0
0001d280  b        #0x1c610
0001d284  udf      #0
0001d288  udf      #0
0001d28c  udf      #0
0001d290  b        #0x1c6c4
0001d294  udf      #0
0001d298  udf      #0
0001d29c  udf      #0
0001d2a0  b        #0x17614
0001d2a4  b        #0x176e8
0001d2a8  b        #0x18b08
0001d2ac  b        #0x1c6d8
0001d2b0  b        #0x10e8c
0001d2b4  b        #0x155c4
0001d2b8  b        #0x1573c
0001d2bc  b        #0x1575c
0001d2c0  b        #0x1577c
0001d2c4  b        #0x1579c
0001d2c8  b        #0x158d0
0001d2cc  b        #0x158f0
0001d2d0  b        #0x15910
0001d2d4  b        #0x15930
0001d2d8  b        #0x15950
0001d2dc  b        #0x15970
0001d2e0  b        #0x159c4
0001d2e4  b        #0x159d4
0001d2e8  b        #0x15a14
0001d2ec  b        #0x15a54
0001d2f0  b        #0x15a74
0001d2f4  b        #0x15ab4
0001d2f8  b        #0x15ad4
0001d2fc  b        #0x16408
0001d300  b        #0x16428
0001d304  b        #0x16448
0001d308  b        #0x16468
0001d30c  b        #0x16488
0001d310  b        #0x164a8
0001d314  b        #0x164c8
0001d318  b        #0x16518
0001d31c  b        #0x16540
0001d320  b        #0x16578
0001d324  b        #0x168e0
0001d328  b        #0x16900
0001d32c  b        #0x18e7c
0001d330  b        #0x1b4d4
0001d334  b        #0x1c794
0001d338  udf      #0
0001d33c  udf      #0
0001d340  b        #0x1c860
0001d344  udf      #0
0001d348  udf      #0
0001d34c  udf      #0
0001d350  b        #0x1510c
0001d354  b        #0x1cb58
0001d358  bti      c
0001d35c  sub      sp, sp, #0x10
0001d360  cbz      w0, #0x1d3b4
0001d364  cmp      w0, #0
0001d368  cneg     w8, w0, mi
0001d36c  clz      w9, w8
0001d370  lsr      x12, x8, #1
0001d374  add      w10, w9, #0x51
0001d378  mvn      w11, w10
0001d37c  tst      x10, #0x40
0001d380  lsl      x8, x8, x10
0001d384  mov      w10, #0x401e
0001d388  lsr      x11, x12, x11
0001d38c  sub      w9, w10, w9
0001d390  csel     x11, x8, x11, ne
0001d394  and      w10, w0, #0x80000000
0001d398  eor      x11, x11, #0x1000000000000
0001d39c  csel     x8, xzr, x8, ne
0001d3a0  add      x9, x11, x9, lsl #48
0001d3a4  orr      x9, x9, x10, lsl #32
0001d3a8  stp      x8, x9, [sp]
0001d3ac  ldr      q0, [sp], #0x10
0001d3b0  ret      
0001d3b4  adrp     x8, #0x8000
0001d3b8  ldr      q0, [x8, #0xb0]
0001d3bc  add      sp, sp, #0x10
0001d3c0  ret      
0001d3c4  bti      c
0001d3c8  sub      sp, sp, #0xd0
0001d3cc  stp      x22, x21, [sp, #0xb0]
0001d3d0  stp      x20, x19, [sp, #0xc0]
0001d3d4  stp      q1, q0, [sp, #0x90]
0001d3d8  mov      w0, #-0x7fff
0001d3dc  ldp      x12, x17, [sp, #0xa0]
0001d3e0  mov      w2, #-0x7ffe
0001d3e4  ldp      x13, x15, [sp, #0x90]
0001d3e8  ubfx     x9, x17, #0x30, #0xf
0001d3ec  and      x11, x17, #0xffffffffffff
0001d3f0  ubfx     x16, x17, #0x20, #0x10
0001d3f4  add      w1, w9, w0
0001d3f8  eor      x8, x15, x17
0001d3fc  ubfx     x10, x15, #0x30, #0xf
0001d400  and      x14, x15, #0xffffffffffff
0001d404  and      x8, x8, #0x8000000000000000
0001d408  cmp      w1, w2
0001d40c  b.lo     #0x1d55c
0001d410  add      w1, w10, w0
0001d414  cmp      w1, w0
0001d418  b.ls     #0x1d55c
0001d41c  mov      w15, wzr
0001d420  lsl      x17, x13, #0xf
0001d424  lsr      x0, x12, #0x20
0001d428  and      x1, x17, #0xffff8000
0001d42c  ubfx     x2, x13, #0x11, #0x20
0001d430  and      x3, x12, #0xffffffff
0001d434  extr     x13, x14, x13, #0x31
0001d438  mul      x5, x1, x0
0001d43c  ubfx     x4, x14, #0x11, #0x20
0001d440  mul      x6, x2, x3
0001d444  orr      x16, x16, #0x10000
0001d448  umull    x14, w17, w11
0001d44c  orr      x4, x4, #0x80000000
0001d450  mul      x7, x2, x0
0001d454  adds     x5, x5, x6
0001d458  adcs     x19, xzr, xzr
0001d45c  and      x6, x11, #0xffffffff
0001d460  umull    x20, w13, w12
0001d464  adds     x14, x14, x7
0001d468  adcs     x7, xzr, xzr
0001d46c  mul      x1, x1, x16
0001d470  mul      x21, x2, x6
0001d474  adds     x14, x14, x20
0001d478  adcs     x7, x7, xzr
0001d47c  and      x20, x13, #0xffffffff
0001d480  mul      x3, x4, x3
0001d484  adds     x1, x1, x21
0001d488  adcs     x21, xzr, xzr
0001d48c  mul      x22, x20, x0
0001d490  adds     x1, x1, x3
0001d494  mul      x3, x4, x6
0001d498  adcs     x6, x21, xzr
0001d49c  mul      x20, x20, x16
0001d4a0  adds     x1, x1, x22
0001d4a4  umull    x12, w17, w12
0001d4a8  adcs     x6, x6, xzr
0001d4ac  mul      x2, x2, x16
0001d4b0  adds     x17, x20, x3
0001d4b4  extr     x3, x19, x5, #0x20
0001d4b8  adcs     x19, xzr, xzr
0001d4bc  mul      x0, x4, x0
0001d4c0  adds     x12, x12, x5, lsl #32
0001d4c4  umull    x11, w13, w11
0001d4c8  adcs     x5, xzr, xzr
0001d4cc  add      w9, w9, w10
0001d4d0  adds     x14, x14, x3
0001d4d4  adcs     x3, xzr, xzr
0001d4d8  adds     x14, x14, x1, lsl #32
0001d4dc  adcs     x3, x3, xzr
0001d4e0  adds     x13, x0, x2
0001d4e4  adcs     x0, xzr, xzr
0001d4e8  adds     x11, x13, x11
0001d4ec  adcs     x13, x0, xzr
0001d4f0  extr     x0, x6, x1, #0x20
0001d4f4  madd     x13, x4, x16, x13
0001d4f8  extr     x16, x19, x17, #0x20
0001d4fc  adds     x11, x11, x7
0001d500  adcs     x13, x13, xzr
0001d504  adds     x11, x11, x17, lsl #32
0001d508  adcs     x13, x13, x16
0001d50c  adds     x11, x11, x0
0001d510  adcs     x13, x13, xzr
0001d514  adds     x11, x11, x3
0001d518  adcs     x10, x13, xzr
0001d51c  add      w13, w9, w15
0001d520  mov      w15, #-0x3fff
0001d524  add      x9, x5, x14
0001d528  add      w13, w13, w15
0001d52c  tbnz     x10, #0x30, #0x1d598
0001d530  extr     x10, x10, x11, #0x3f
0001d534  extr     x11, x11, x9, #0x3f
0001d538  extr     x9, x9, x12, #0x3f
0001d53c  lsl      x12, x12, #1
0001d540  mov      w14, #0x7fff
0001d544  cmp      w13, w14
0001d548  b.ge     #0x1d5a8
0001d54c  cmp      w13, #0
0001d550  b.le     #0x1d62c
0001d554  bfi      x10, x13, #0x30, #0x10
0001d558  b        #0x1d724
0001d55c  and      x0, x17, #0x7fffffffffffffff
0001d560  cmp      x12, #0
0001d564  mov      x1, #0x7fff000000000000
0001d568  cset     w2, eq
0001d56c  cmp      x0, x1
0001d570  cset     w3, lo
0001d574  csel     w2, w2, w3, eq
0001d578  tbnz     w2, #0, #0x1d5c4
0001d57c  orr      x8, x17, #0x800000000000
0001d580  stp      x12, x8, [sp]
0001d584  ldr      q0, [sp]
0001d588  ldp      x20, x19, [sp, #0xc0]
0001d58c  ldp      x22, x21, [sp, #0xb0]
0001d590  add      sp, sp, #0xd0
0001d594  ret      
0001d598  add      w13, w13, #1
0001d59c  mov      w14, #0x7fff
0001d5a0  cmp      w13, w14
0001d5a4  b.lt     #0x1d54c
0001d5a8  orr      x8, x8, #0x7fff000000000000
0001d5ac  stp      xzr, x8, [sp, #0x60]
0001d5b0  ldr      q0, [sp, #0x60]
0001d5b4  ldp      x20, x19, [sp, #0xc0]
0001d5b8  ldp      x22, x21, [sp, #0xb0]
0001d5bc  add      sp, sp, #0xd0
0001d5c0  ret      
0001d5c4  and      x17, x15, #0x7fffffffffffffff
0001d5c8  cmp      x13, #0
0001d5cc  cset     w2, eq
0001d5d0  cmp      x17, x1
0001d5d4  cset     w1, lo
0001d5d8  csel     w1, w2, w1, eq
0001d5dc  tbnz     w1, #0, #0x1d5fc
0001d5e0  orr      x8, x15, #0x800000000000
0001d5e4  stp      x13, x8, [sp, #0x10]
0001d5e8  ldr      q0, [sp, #0x10]
0001d5ec  ldp      x20, x19, [sp, #0xc0]
0001d5f0  ldp      x22, x21, [sp, #0xb0]
0001d5f4  add      sp, sp, #0xd0
0001d5f8  ret      
0001d5fc  eor      x15, x0, #0x7fff000000000000
0001d600  orr      x15, x12, x15
0001d604  cbnz     x15, #0x1d654
0001d608  orr      x9, x13, x17
0001d60c  cbz      x9, #0x1d780
0001d610  orr      x8, x8, #0x7fff000000000000
0001d614  stp      xzr, x8, [sp, #0x20]
0001d618  ldr      q0, [sp, #0x20]
0001d61c  ldp      x20, x19, [sp, #0xc0]
0001d620  ldp      x22, x21, [sp, #0xb0]
0001d624  add      sp, sp, #0xd0
0001d628  ret      
0001d62c  mov      w14, #1
0001d630  sub      w13, w14, w13
0001d634  cmp      w13, #0x80
0001d638  b.lo     #0x1d684
0001d63c  stp      xzr, x8, [sp, #0x70]
0001d640  ldr      q0, [sp, #0x70]
0001d644  ldp      x20, x19, [sp, #0xc0]
0001d648  ldp      x22, x21, [sp, #0xb0]
0001d64c  add      sp, sp, #0xd0
0001d650  ret      
0001d654  eor      x15, x17, #0x7fff000000000000
0001d658  orr      x15, x13, x15
0001d65c  cbnz     x15, #0x1d798
0001d660  orr      x9, x12, x0
0001d664  cbz      x9, #0x1d780
0001d668  orr      x8, x8, #0x7fff000000000000
0001d66c  stp      xzr, x8, [sp, #0x30]
0001d670  ldr      q0, [sp, #0x30]
0001d674  ldp      x20, x19, [sp, #0xc0]
0001d678  ldp      x22, x21, [sp, #0xb0]
0001d67c  add      sp, sp, #0xd0
0001d680  ret      
0001d684  mov      w14, #0x80
0001d688  lsr      x15, x12, #1
0001d68c  sub      x14, x14, x13
0001d690  lsr      x17, x11, #1
0001d694  mvn      w16, w14
0001d698  tst      x14, #0x40
0001d69c  mvn      w0, w13
0001d6a0  lsl      x1, x9, x14
0001d6a4  lsr      x15, x15, x16
0001d6a8  lsr      x16, x17, x16
0001d6ac  lsl      x17, x12, x14
0001d6b0  orr      x15, x1, x15
0001d6b4  lsl      x1, x10, x14
0001d6b8  csel     x15, x17, x15, ne
0001d6bc  csel     x17, xzr, x17, ne
0001d6c0  lsl      x14, x11, x14
0001d6c4  orr      x16, x1, x16
0001d6c8  orr      x15, x17, x15
0001d6cc  csel     x16, x14, x16, ne
0001d6d0  csel     x14, xzr, x14, ne
0001d6d4  cmp      x15, #0
0001d6d8  lsl      x15, x9, #1
0001d6dc  lsr      x12, x12, x13
0001d6e0  lsl      x15, x15, x0
0001d6e4  cset     w17, ne
0001d6e8  orr      x12, x15, x12
0001d6ec  lsr      x9, x9, x13
0001d6f0  tst      x13, #0x40
0001d6f4  csel     x12, x9, x12, ne
0001d6f8  lsr      x11, x11, x13
0001d6fc  orr      x12, x14, x12
0001d700  lsl      x14, x10, #1
0001d704  lsl      x14, x14, x0
0001d708  csel     x9, xzr, x9, ne
0001d70c  orr      x11, x14, x11
0001d710  lsr      x10, x10, x13
0001d714  orr      x9, x16, x9
0001d718  orr      x12, x12, x17
0001d71c  csel     x11, x10, x11, ne
0001d720  csel     x10, xzr, x10, ne
0001d724  cmp      x12, #0
0001d728  mov      x14, #-0x8000000000000000
0001d72c  cset     w13, eq
0001d730  cmp      x9, #0
0001d734  cset     w15, ge
0001d738  cmp      x9, x14
0001d73c  csel     w13, w13, w15, eq
0001d740  orr      x8, x10, x8
0001d744  tbnz     w13, #0, #0x1d750
0001d748  adds     x11, x11, #1
0001d74c  b        #0x1d764
0001d750  eor      x9, x9, #0x8000000000000000
0001d754  orr      x9, x12, x9
0001d758  cbnz     x9, #0x1d768
0001d75c  and      x9, x11, #1
0001d760  adds     x11, x11, x9
0001d764  adcs     x8, x8, xzr
0001d768  stp      x11, x8, [sp, #0x80]
0001d76c  ldr      q0, [sp, #0x80]
0001d770  ldp      x20, x19, [sp, #0xc0]
0001d774  ldp      x22, x21, [sp, #0xb0]
0001d778  add      sp, sp, #0xd0
0001d77c  ret      
0001d780  adrp     x8, #0x8000
0001d784  ldr      q0, [x8, #0xd0]
0001d788  ldp      x20, x19, [sp, #0xc0]
0001d78c  ldp      x22, x21, [sp, #0xb0]
0001d790  add      sp, sp, #0xd0
0001d794  ret      
0001d798  orr      x15, x12, x0
0001d79c  cbz      x15, #0x1d800
0001d7a0  orr      x15, x13, x17
0001d7a4  cbz      x15, #0x1d818
0001d7a8  lsr      x15, x0, #0x30
0001d7ac  cbnz     x15, #0x1d830
0001d7b0  cmp      x11, #0
0001d7b4  cset     w15, eq
0001d7b8  csel     x16, x12, x11, eq
0001d7bc  clz      x16, x16
0001d7c0  add      w15, w16, w15, lsl #6
0001d7c4  sub      w16, w15, #0xf
0001d7c8  mvn      w0, w16
0001d7cc  tst      x16, #0x40
0001d7d0  lsl      x1, x12, x16
0001d7d4  lsr      x12, x12, #1
0001d7d8  lsl      x11, x11, x16
0001d7dc  lsr      x12, x12, x0
0001d7e0  orr      x11, x11, x12
0001d7e4  csel     x2, xzr, x1, ne
0001d7e8  mov      w12, #0x10
0001d7ec  csel     x11, x1, x11, ne
0001d7f0  sub      w15, w12, w15
0001d7f4  lsr      x16, x11, #0x20
0001d7f8  mov      x12, x2
0001d7fc  b        #0x1d834
0001d800  stp      xzr, x8, [sp, #0x40]
0001d804  ldr      q0, [sp, #0x40]
0001d808  ldp      x20, x19, [sp, #0xc0]
0001d80c  ldp      x22, x21, [sp, #0xb0]
0001d810  add      sp, sp, #0xd0
0001d814  ret      
0001d818  stp      xzr, x8, [sp, #0x50]
0001d81c  ldr      q0, [sp, #0x50]
0001d820  ldp      x20, x19, [sp, #0xc0]
0001d824  ldp      x22, x21, [sp, #0xb0]
0001d828  add      sp, sp, #0xd0
0001d82c  ret      
0001d830  mov      w15, wzr
0001d834  lsr      x17, x17, #0x30
0001d838  cbnz     x17, #0x1d420
0001d83c  cmp      x14, #0
0001d840  cset     w17, eq
0001d844  csel     x0, x13, x14, eq
0001d848  clz      x0, x0
0001d84c  add      w17, w0, w17, lsl #6
0001d850  sub      w0, w17, #0xf
0001d854  mvn      w1, w0
0001d858  tst      x0, #0x40
0001d85c  lsl      x2, x13, x0
0001d860  lsr      x13, x13, #1
0001d864  lsl      x14, x14, x0
0001d868  lsr      x13, x13, x1
0001d86c  orr      x13, x14, x13
0001d870  csel     x0, xzr, x2, ne
0001d874  csel     x14, x2, x13, ne
0001d878  sub      w13, w15, w17
0001d87c  add      w15, w13, #0x10
0001d880  mov      x13, x0
0001d884  b        #0x1d420
0001d888  bti      c
0001d88c  mov      x11, #-0x3c01000000000000
0001d890  str      q0, [sp, #-0x10]!
0001d894  ldp      x9, x8, [sp]
0001d898  mov      x12, #-0x43ff000000000000
0001d89c  and      x10, x8, #0x7fffffffffffffff
0001d8a0  add      x11, x10, x11
0001d8a4  add      x12, x10, x12
0001d8a8  cmp      x11, x12
0001d8ac  b.hs     #0x1d8e8
0001d8b0  extr     x10, x8, x9, #0x3c
0001d8b4  and      x9, x9, #0xfffffffffffffff
0001d8b8  mov      x11, #1
0001d8bc  movk     x11, #0x800, lsl #48
0001d8c0  cmp      x9, x11
0001d8c4  b.lo     #0x1d924
0001d8c8  mov      x9, #1
0001d8cc  movk     x9, #0x4000, lsl #48
0001d8d0  add      x9, x10, x9
0001d8d4  and      x8, x8, #0x8000000000000000
0001d8d8  orr      x8, x9, x8
0001d8dc  fmov     d0, x8
0001d8e0  add      sp, sp, #0x10
0001d8e4  ret      
0001d8e8  cmp      x9, #0
0001d8ec  mov      x11, #0x7fff000000000000
0001d8f0  cset     w12, eq
0001d8f4  cmp      x10, x11
0001d8f8  cset     w11, lo
0001d8fc  csel     w11, w12, w11, eq
0001d900  tbnz     w11, #0, #0x1d950
0001d904  extr     x10, x8, x9, #0x3c
0001d908  mov      x9, #0x7ff8000000000000
0001d90c  bfxil    x9, x10, #0, #0x33
0001d910  and      x8, x8, #0x8000000000000000
0001d914  orr      x8, x9, x8
0001d918  fmov     d0, x8
0001d91c  add      sp, sp, #0x10
0001d920  ret      
0001d924  mov      x11, #0x4000000000000000
0001d928  eor      x12, x9, #0x800000000000000
0001d92c  add      x9, x10, x11
0001d930  cbnz     x12, #0x1d8d4
0001d934  and      x10, x10, #1
0001d938  add      x9, x9, x10
0001d93c  and      x8, x8, #0x8000000000000000
0001d940  orr      x8, x9, x8
0001d944  fmov     d0, x8
0001d948  add      sp, sp, #0x10
0001d94c  ret      
0001d950  mov      x11, #0x43feffffffffffff
0001d954  cmp      x10, x11
0001d958  b.ls     #0x1d974
0001d95c  mov      x9, #0x7ff0000000000000
0001d960  and      x8, x8, #0x8000000000000000
0001d964  orr      x8, x9, x8
0001d968  fmov     d0, x8
0001d96c  add      sp, sp, #0x10
0001d970  ret      
0001d974  lsr      x10, x10, #0x30
0001d978  mov      w11, #0x3b91
0001d97c  cmp      w10, w11
0001d980  b.hs     #0x1d99c
0001d984  mov      x9, xzr
0001d988  and      x8, x8, #0x8000000000000000
0001d98c  orr      x8, x9, x8
0001d990  fmov     d0, x8
0001d994  add      sp, sp, #0x10
0001d998  ret      
0001d99c  mov      w11, #-0x3b81
0001d9a0  mov      w13, #0x3c01
0001d9a4  add      w11, w10, w11
0001d9a8  sub      w10, w13, w10
0001d9ac  mvn      w13, w11
0001d9b0  mov      x12, #0x1000000000000
0001d9b4  bfxil    x12, x8, #0, #0x30
0001d9b8  lsr      x15, x9, #1
0001d9bc  tst      x11, #0x40
0001d9c0  lsl      x14, x9, x11
0001d9c4  lsl      x11, x12, x11
0001d9c8  lsr      x13, x15, x13
0001d9cc  orr      x11, x11, x13
0001d9d0  csel     x16, xzr, x14, ne
0001d9d4  csel     x11, x14, x11, ne
0001d9d8  mvn      w14, w10
0001d9dc  orr      x11, x16, x11
0001d9e0  lsr      x9, x9, x10
0001d9e4  cmp      x11, #0
0001d9e8  lsl      x11, x12, #1
0001d9ec  lsl      x11, x11, x14
0001d9f0  lsr      x13, x12, x10
0001d9f4  cset     w12, ne
0001d9f8  tst      x10, #0x40
0001d9fc  orr      x9, x11, x9
0001da00  csel     x10, xzr, x13, ne
0001da04  csel     x9, x13, x9, ne
0001da08  and      x11, x9, #0xfffffffffffffff
0001da0c  extr     x9, x10, x9, #0x3c
0001da10  orr      x10, x11, x12
0001da14  mov      x11, #1
0001da18  movk     x11, #0x800, lsl #48
0001da1c  cmp      x10, x11
0001da20  b.lo     #0x1da3c
0001da24  add      x9, x9, #1
0001da28  and      x8, x8, #0x8000000000000000
0001da2c  orr      x8, x9, x8
0001da30  fmov     d0, x8
0001da34  add      sp, sp, #0x10
0001da38  ret      
0001da3c  eor      x10, x10, #0x800000000000000
0001da40  cbnz     x10, #0x1d8d4
0001da44  and      x10, x9, #1
0001da48  b        #0x1d8d0
