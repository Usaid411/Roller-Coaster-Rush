TITLE Roller Coaster Rush (MASM + Irvine32)
INCLUDE Irvine32.inc

; ===== Constants =====
FBW         = 80
FBH         = 50
LEADX       = 6
FRONTX      = LEADX+26

GRAV        = 3
VJUMP       = 34
VMIN        = 10
VMAX        = 96
CRMIN       = 16
CRMAX       = 76
BRAKE_AMT   = 2
ACCEL_AMT   = 2

BOOSTCOST   = 10
CRASHINV    = 24
HP_MAX      = 3
HITINV      = 30

NFACES      = 4
NITM        = 24
OBS_GAP     = 150
OBS_SAFE    = 30
FRAME_MS    = 33
CP_DIST     = 300

IT_COIN     = 0
IT_ORB      = 1
IT_GEM      = 2
IT_CLOCK    = 3
IT_OBS      = 4
IT_HEART    = 5

aHud        = 08Fh
aHudY       = 08Eh
aHudD       = 087h
aHudR       = 08Ch
aHudB       = 08Bh
aHudG       = 08Ah
aPan        = 01Fh
aPanY       = 01Eh
aPanC       = 01Bh
aPanR       = 01Ch
aPanG       = 01Ah
aPanD       = 017h
aCrash      = 04Fh

; ===== Macros =====
mSpr MACRO sprName,sw,sh,sx,sy
    mov spPtr,OFFSET sprName
    mov spW,sw
    mov spH,sh
    mov spX,sx
    mov spY,sy
    call DrawSpr
ENDM

mTxt MACRO px,py,pa,ptext
    LOCAL str1
    .data
    str1 BYTE ptext,0
    .code
    mov tX,px
    mov tY,py
    mov tA,pa
    mov esi,OFFSET str1
    call PutStr
ENDM

mNum MACRO px,py,pa,pv
    mov tX,px
    mov tY,py
    mov tA,pa
    mov eax,pv
    call PutNum
ENDM

mBox MACRO bx1,by1,bx2,by2,bfill,bbord
    mov rx1,bx1
    mov ry1,by1
    mov rx2,bx2
    mov ry2,by2
    mov rFill,bfill
    mov rBord,bbord
    call DrawRect
ENDM

; ===== Data: rendering state =====
.data
hOut        DWORD ?
written     DWORD ?
pos         COORD <0,0>
fb          BYTE FBW*FBH dup(0)
bufCh       BYTE 2000 dup(32)
bufAt       WORD 2000 dup(0)
numBuf      BYTE 12 dup(0)

spPtr       DWORD 0
spW         DWORD 0
spH         DWORD 0
spX         SDWORD 0
spY         SDWORD 0
tX          DWORD 0
tY          DWORD 0
tA          DWORD 0
rx1         DWORD 0
ry1         DWORD 0
rx2         DWORD 0
ry2         DWORD 0
rFill       DWORD 0
rBord       DWORD 0
hlTbl       DWORD 0
hlScr       DWORD 0
hlBase      DWORD 0
hlColor     DWORD 0
hlTopC      DWORD 0
coastScr    DWORD 0

; ===== Data: game state =====
frame       DWORD 0
overCnt     DWORD 0
newHi       DWORD 0
hiScore     DWORD 0
cdNum       DWORD 0
cdTick      DWORD 0
faceIdx     DWORD 0
alive       DWORD 1
crashKind   DWORD 0
firstTick   DWORD 1

posFP       DWORD 0
camX        DWORD 0
vel         SDWORD 52
cruise      SDWORD 52
rush        DWORD 0
dist        DWORD 0
nextCp      DWORD CP_DIST
multV       DWORD 1
boostM      SDWORD 40
boostT      SDWORD 0
invuln      SDWORD 0
health      SDWORD HP_MAX
timeLeft    SDWORD 60
lastMs      DWORD 0
pHgt        SDWORD 0
pVel        SDWORD 0
pBuf        SDWORD 0
pScore      DWORD 0
nColl       DWORD 0
nCoins      DWORD 0
combo       DWORD 0
msgT        SDWORD 0
msgIdx      DWORD 0
msgVal      DWORD 0
carX        DWORD 0
carBase     SDWORD 0
tilt        SDWORD 0
wlPtr       DWORD 0
shake       SDWORD 0
brakeOn     DWORD 0
accelOn     DWORD 0

; ===== Data: track and items =====
trk         BYTE 512 dup(34)
genCol      DWORD 0
curH        SDWORD 34
segH0       SDWORD 34
segH1       SDWORD 34
segJ        DWORD 0
nextPeak    DWORD 1
itemCol     DWORD 60
lastObsCol  SDWORD 100
lastItemCol SDWORD -999
trailLeft   SDWORD 0
smooth      BYTE 0,0,1,2,3,4,6,8,10,12,15,17,20,23,26,29,32,35,38,41
            BYTE 44,47,49,52,54,56,58,60,61,62,63,64,64

itmOn       BYTE NITM dup(0)
itmT        BYTE NITM dup(0)
itmC        SDWORD NITM dup(0)
itmY        SDWORD NITM dup(0)
itmOff      DWORD 7,8,22,17,6,8
itmSprTab   DWORD OFFSET sprCoin,OFFSET sprOrb,OFFSET sprGem,OFFSET sprClock,OFFSET sprObstacle,OFFSET sprHeart
digTab      DWORD OFFSET sprD1,OFFSET sprD2,OFFSET sprD3
carTab      DWORD OFFSET carBody2,OFFSET carBody1,OFFSET carBody0
hiFile      BYTE "highscore.dat",0
fileHandle  DWORD ?

; ===== Data: background tables =====
skyTbl      BYTE 1,9,11, 4,12,14, 0,1,9, 6,2,0
farTbl      BYTE 6,7,8,8,9,9,8,8,7,6,5,5,4,4,5,6
            BYTE 7,7,8,9,9,8,7,6,5,5,4,4,5,5,6,6
nearTbl     BYTE 3,3,4,4,5,5,6,6,6,5,5,4,4,3,3,2
            BYTE 2,3,3,4,5,5,6,6,5,5,4,4,3,3,3,3
coastTbl    BYTE 10,12,14,16,18,20,21,22,22,21,20,18,16,14,12,10
            BYTE 9,8,8,8,9,10,11,12,13,13,12,12,11,11,10,10

; ===== Data: sprites =====
carBody0    BYTE "..CCCCCCCC.."
            BYTE "444444444444"
            BYTE "4EEEEEEEEEE4"
            BYTE "444444444444"
carBody1    BYTE "..DDDDDDDD.."
            BYTE "555555555555"
            BYTE "5EEEEEEEEEE5"
            BYTE "555555555555"
carBody2    BYTE "..99999999.."
            BYTE "111111111111"
            BYTE "1EEEEEEEEEE1"
            BYTE "111111111111"
wheelA      BYTE ".8F8....8F8."
wheelB      BYTE ".F8F....F8F."

facePre     BYTE ".0000."
            BYTE "0FFFF0"
            BYTE "F0FF0F"
            BYTE "FFFFFF"
            BYTE ".F44F."
            BYTE "..FF.."
            BYTE ".6666."
            BYTE "6FFFF6"
            BYTE "F0FF0F"
            BYTE "FFFFFF"
            BYTE ".FCCF."
            BYTE "..FF.."
            BYTE ".EEEE."
            BYTE "EEEEEE"
            BYTE "E0EE0E"
            BYTE "EEEEEE"
            BYTE "E0EE0E"
            BYTE ".E00E."
            BYTE ".7777."
            BYTE "777777"
            BYTE "7B77B7"
            BYTE "777777"
            BYTE "788887"
            BYTE ".7777."
facePix     BYTE 108 dup('.')

sprSun      BYTE "..EEE.."
            BYTE ".EEEEE."
            BYTE "EEEEEEE"
            BYTE "EEEEEEE"
            BYTE "EEEEEEE"
            BYTE ".EEEEE."
            BYTE "..EEE.."

sprCloud    BYTE "....FFFF......"
            BYTE "..FFFFFFFFF..."
            BYTE ".FFFFFFFFFFFF."
            BYTE "FFFFFFFFFFFFFF"
            BYTE ".BBBBBBBBBBBB."

sprWheel    BYTE "...CCCCC..."
            BYTE "..C..C..C.."
            BYTE ".CC..C..CC."
            BYTE "C..C.C.C..C"
            BYTE "C...CCC...C"
            BYTE "CCCCCECCCCC"
            BYTE "C...CCC...C"
            BYTE "C..C.C.C..C"
            BYTE ".CC..C..CC."
            BYTE "..C..C..C.."
            BYTE "...CCCCC..."
            BYTE "....4.4...."
            BYTE "...4...4..."

sprFlameA   BYTE "..4CEE"
            BYTE "4CEEEE"
            BYTE "..4CEE"
sprFlameB   BYTE ".4CEEE"
            BYTE "..CEEE"
            BYTE "4.4CEE"

sprCoin     BYTE ".666."
            BYTE "6EEE6"
            BYTE "6EFE6"
            BYTE "6EEE6"
            BYTE ".666."
sprOrb      BYTE ".333."
            BYTE "3BFB3"
            BYTE "3FFF3"
            BYTE "3BFB3"
            BYTE ".333."
sprGem      BYTE "..D.."
            BYTE ".DFD."
            BYTE "DFFFD"
            BYTE ".DFD."
            BYTE "..D.."
sprClock    BYTE ".777."
            BYTE "7F0F7"
            BYTE "7F007"
            BYTE "7FFF7"
            BYTE ".777."
sprObstacle BYTE ".C.C."
            BYTE "CCCCC"
            BYTE "C7C7C"
            BYTE "CCCCC"
            BYTE ".C.C."

sprHeart    BYTE ".C.C."
            BYTE "CCCCC"
            BYTE "CCCCC"
            BYTE ".CCC."
            BYTE "..C.."

sprD1       BYTE "..E.."
            BYTE ".EE.."
            BYTE "..E.."
            BYTE "..E.."
            BYTE "..E.."
            BYTE "..E.."
            BYTE ".EEE."
sprD2       BYTE "EEEEE"
            BYTE "....E"
            BYTE "....E"
            BYTE "EEEEE"
            BYTE "E...."
            BYTE "E...."
            BYTE "EEEEE"
sprD3       BYTE "EEEEE"
            BYTE "....E"
            BYTE "....E"
            BYTE ".EEEE"
            BYTE "....E"
            BYTE "....E"
            BYTE "EEEEE"

; ===== Entry point =====
.code
main PROC
    call Randomize
    INVOKE GetStdHandle,STD_OUTPUT_HANDLE
    mov hOut,eax
    call LoadHigh
    mov eax,7
    call SetTextColor
    call Clrscr
    mov dh,24
    mov dl,79
    call Gotoxy
MenuLoop:
    call MenuScreen
    cmp eax,0
    je Quit
PlayLoop:
    call PlayGame
    cmp eax,1
    je PlayLoop
    cmp eax,2
    je MenuLoop
Quit:
    mov eax,7
    call SetTextColor
    call Clrscr
    INVOKE ExitProcess,0
main ENDP

; ===== Rendering: half-block framebuffer =====
DrawSpr PROC USES eax ebx ecx edx esi edi
    mov esi,spPtr
    mov ebx,0
RowL:
    mov edx,spY
    add edx,ebx
    cmp edx,0
    jl NextRow
    cmp edx,FBH
    jge NextRow
    imul edx,FBW
    add edx,OFFSET fb
    mov ecx,0
ColL:
    movzx eax,BYTE PTR [esi+ecx]
    cmp al,'.'
    je NextC
    cmp al,'9'
    jbe Dig
    sub al,55
    jmp Got
Dig:
    sub al,48
Got:
    mov edi,spX
    add edi,ecx
    cmp edi,0
    jl NextC
    cmp edi,FBW
    jge NextC
    mov [edx+edi],al
NextC:
    inc ecx
    cmp ecx,spW
    jb ColL
NextRow:
    add esi,spW
    inc ebx
    cmp ebx,spH
    jb RowL
    ret
DrawSpr ENDP

DrawWrap PROC
    sub eax,ebx
    jge DW1
    add eax,80
DW1:
    mov spX,eax
    call DrawSpr
    sub spX,80
    call DrawSpr
    ret
DrawWrap ENDP

DrawRect PROC USES eax ebx ecx edx edi
    mov ebx,ry1
DRowLp:
    mov edx,ebx
    imul edx,FBW
    add edx,OFFSET fb
    mov edi,edx
    add edi,rx1
    mov ecx,rx2
    sub ecx,rx1
    inc ecx
    mov al,BYTE PTR rFill
    cmp ebx,ry1
    je DRB
    cmp ebx,ry2
    jne DRF
DRB:
    mov al,BYTE PTR rBord
DRF:
    cld
    rep stosb
    mov al,BYTE PTR rBord
    mov ecx,rx1
    mov [edx+ecx],al
    mov ecx,rx2
    mov [edx+ecx],al
    inc ebx
    cmp ebx,ry2
    jbe DRowLp
    ret
DrawRect ENDP

Convert PROC USES eax ebx ecx edx esi edi
    cld
    mov esi,OFFSET fb
    mov edi,OFFSET bufAt
    mov ebx,25
CRow:
    mov ecx,80
CCol:
    movzx eax,BYTE PTR [esi]
    movzx edx,BYTE PTR [esi+80]
    shl edx,4
    or eax,edx
    mov [edi],ax
    inc esi
    add edi,2
    dec ecx
    jnz CCol
    add esi,80
    dec ebx
    jnz CRow
    mov edi,OFFSET bufCh
    mov ecx,2000
    mov al,223
    rep stosb
    ret
Convert ENDP

Flush PROC USES eax ebx esi edi
    mov esi,OFFSET bufCh
    mov edi,OFFSET bufAt
    mov ebx,0
FL1:
    mov pos.Y,bx
    mov pos.X,0
    INVOKE WriteConsoleOutputCharacter,hOut,esi,80,pos,ADDR written
    INVOKE WriteConsoleOutputAttribute,hOut,edi,80,pos,ADDR written
    add esi,80
    add edi,160
    inc ebx
    cmp ebx,25
    jb FL1
    ret
Flush ENDP

PutStr PROC USES eax ebx ecx
    mov ebx,tY
    imul ebx,80
    add ebx,tX
    mov ecx,tA
PS1:
    mov al,[esi]
    cmp al,0
    je PS2
    mov bufCh[ebx],al
    mov bufAt[ebx*2],cx
    inc esi
    inc ebx
    jmp PS1
PS2:
    ret
PutStr ENDP

PutNum PROC USES eax ebx edx esi edi
    mov edi,OFFSET numBuf+11
    mov BYTE PTR [edi],0
    mov ebx,10
PN1:
    xor edx,edx
    div ebx
    add dl,'0'
    dec edi
    mov [edi],dl
    test eax,eax
    jnz PN1
    mov esi,edi
    call PutStr
    ret
PutNum ENDP

; ===== Procedural track generation =====
NextTarget PROC USES eax
    mov eax,5
    call RandomRange
    cmp nextPeak,1
    jne NT_val
    cmp eax,0
    jne NT_p1
    mov segH1,22
    jmp NT_end
NT_p1:
    mov eax,10
    call RandomRange
    add eax,24
    mov segH1,eax
    jmp NT_end
NT_val:
    cmp eax,0
    jne NT_v1
    mov segH1,44
    jmp NT_end
NT_v1:
    mov eax,8
    call RandomRange
    add eax,36
    mov segH1,eax
NT_end:
    xor nextPeak,1
    ret
NextTarget ENDP

; ===== Item spawning: coin trails, orbs, gems, clocks, obstacles =====
SpawnItem PROC USES eax ebx ecx edx
    mov ebx,0
SI_f:
    cmp itmOn[ebx],0
    je SI_found
    inc ebx
    cmp ebx,NITM
    jb SI_f
    jmp SI_next
SI_found:
    cmp trailLeft,0
    jle SI_pick
    dec trailLeft
    mov ecx,IT_COIN
    jmp SI_set
SI_pick:
    mov eax,100
    call RandomRange
    cmp eax,12
    jb SI_try_obs
    cmp eax,50
    jb SI_trail
    cmp eax,70
    jb SI_orb
    cmp eax,86
    jb SI_gem
    cmp eax,95
    jb SI_clock
    jmp SI_heart
SI_try_obs:
    mov eax,genCol
    sub eax,lastObsCol
    cmp eax,OBS_GAP
    jl SI_trail
    mov eax,genCol
    sub eax,lastItemCol
    cmp eax,OBS_SAFE
    jl SI_trail
    mov ecx,IT_OBS
    mov eax,genCol
    mov lastObsCol,eax
    jmp SI_set
SI_trail:
    mov ecx,IT_COIN
    mov eax,4
    call RandomRange
    add eax,2
    mov trailLeft,eax
    jmp SI_set
SI_orb:
    mov ecx,IT_ORB
    jmp SI_set
SI_gem:
    mov ecx,IT_GEM
    jmp SI_set
SI_heart:
    mov ecx,IT_HEART
    jmp SI_set
SI_clock:
    mov ecx,IT_CLOCK
SI_set:
    mov itmOn[ebx],1
    mov itmT[ebx],cl
    mov eax,genCol
    mov itmC[ebx*4],eax
    mov eax,curH
    sub eax,itmOff[ecx*4]
    mov itmY[ebx*4],eax
    mov eax,genCol
    mov lastItemCol,eax
SI_next:
    mov eax,8
    cmp trailLeft,0
    jg SI_gap
    mov eax,24
    call RandomRange
    add eax,26
SI_gap:
    add eax,genCol
    mov itemCol,eax
    ret
SpawnItem ENDP

GenColumn PROC USES eax ebx ecx edx
    mov ebx,segJ
    movzx ecx,smooth[ebx]
    mov eax,segH1
    sub eax,segH0
    imul eax,ecx
    sar eax,6
    add eax,segH0
    mov curH,eax
    mov ebx,genCol
    and ebx,511
    mov trk[ebx],al
    mov eax,genCol
    cmp eax,itemCol
    jne GC_ni
    call SpawnItem
GC_ni:
    inc genCol
    inc segJ
    cmp segJ,32
    jb GC_done
    mov segJ,0
    mov eax,segH1
    mov segH0,eax
    call NextTarget
GC_done:
    ret
GenColumn ENDP

EnsureGen PROC USES eax
EG_l:
    mov eax,camX
    add eax,160
    cmp genCol,eax
    jae EG_d
    call GenColumn
    jmp EG_l
EG_d:
    ret
EnsureGen ENDP

InitTrack PROC USES eax ecx edi
    cld
    mov edi,OFFSET trk
    mov ecx,512
    mov al,34
    rep stosb
    mov edi,OFFSET itmOn
    mov ecx,NITM
    mov al,0
    rep stosb
    mov genCol,0
    mov segH0,34
    mov segH1,34
    mov segJ,0
    mov nextPeak,1
    mov itemCol,60
    mov lastObsCol,100
    mov lastItemCol,-999
    mov trailLeft,0
    call EnsureGen
    ret
InitTrack ENDP

; ===== Parallax world: sky, hills, background coaster, track =====
HillLayer PROC USES eax ebx ecx edx esi edi
    mov esi,0
HL1:
    mov eax,esi
    add eax,hlScr
    and eax,31
    mov edi,hlTbl
    movzx ecx,BYTE PTR [edi+eax]
    mov edx,hlBase
    sub edx,ecx
    mov ebx,edx
    imul ebx,FBW
    add ebx,esi
    add ebx,OFFSET fb
    mov al,BYTE PTR hlTopC
    mov [ebx],al
    add ebx,FBW
    inc edx
HL2:
    cmp edx,44
    jae HL3
    mov al,BYTE PTR hlColor
    mov [ebx],al
    add ebx,FBW
    inc edx
    jmp HL2
HL3:
    inc esi
    cmp esi,FBW
    jb HL1
    ret
HillLayer ENDP

CoasterLayer PROC USES eax ebx ecx edx esi edi
    mov esi,0
CL_l:
    mov eax,esi
    add eax,coastScr
    mov edx,eax
    and eax,31
    movzx ecx,coastTbl[eax]
    mov ebx,40
    sub ebx,ecx
    imul edi,ebx,FBW
    add edi,esi
    add edi,OFFSET fb
    mov BYTE PTR [edi],13
    mov BYTE PTR [edi+FBW],5
    mov BYTE PTR [edi+FBW*2],5
    test edx,3
    jnz CL_n
    lea ecx,[ebx+3]
CL_s:
    cmp ecx,44
    jae CL_n
    imul edi,ecx,FBW
    add edi,esi
    mov fb[edi],5
    inc ecx
    jmp CL_s
CL_n:
    inc esi
    cmp esi,FBW
    jb CL_l
    ret
CoasterLayer ENDP

DrawSpeedFx PROC USES eax ecx edi
    cmp vel,64
    jl DSF_d
    mov eax,vel
    sub eax,50
    shr eax,4
    add eax,1
    cmp eax,6
    jle DSF_ok
    mov eax,6
DSF_ok:
    mov ecx,eax
DSF_l:
    push ecx
    mov eax,72
    call RandomRange
    mov edi,eax
    mov eax,30
    call RandomRange
    add eax,6
    imul eax,FBW
    add edi,eax
    add edi,OFFSET fb
    mov al,15
    mov ecx,7
    rep stosb
    pop ecx
    dec ecx
    jnz DSF_l
DSF_d:
    ret
DrawSpeedFx ENDP

DrawTrack PROC USES eax ebx ecx edx esi edi
    mov esi,0
TK_l:
    mov ebx,camX
    add ebx,esi
    mov edx,ebx
    and ebx,511
    movzx ecx,trk[ebx]
    add ecx,shake
    imul edi,ecx,FBW
    add edi,esi
    add edi,OFFSET fb
    mov BYTE PTR [edi],15
    mov BYTE PTR [edi+FBW],7
    mov BYTE PTR [edi+FBW*2],8
    mov eax,edx
    and eax,7
    cmp eax,2
    jae TK_p
    mov BYTE PTR [edi+FBW*3],8
TK_p:
    mov eax,edx
    and eax,15
    cmp eax,2
    jae TK_n
    mov bl,8
    cmp eax,0
    jne TK_c
    mov bl,7
TK_c:
    add ecx,4
TK_v:
    cmp ecx,44
    jae TK_n
    imul edi,ecx,FBW
    add edi,esi
    mov fb[edi],bl
    inc ecx
    jmp TK_v
TK_n:
    inc esi
    cmp esi,FBW
    jb TK_l
    ret
DrawTrack ENDP

DrawWorld PROC USES eax ebx ecx edx esi edi
    mov eax,camX
    xor edx,edx
    mov ecx,1800
    div ecx
    and eax,3
    imul eax,3
    lea esi,[skyTbl+eax]
    cld
    mov edi,OFFSET fb
    mov ecx,160
    mov al,8
    rep stosb
    mov al,[esi]
    mov ecx,320
    rep stosb
    mov al,[esi+1]
    mov ecx,800
    rep stosb
    mov al,[esi+2]
    mov ecx,2240
    rep stosb
    mov ecx,80
    mov al,10
    rep stosb
    mov ecx,240
    mov al,2
    rep stosb
    mov ecx,160
    mov al,8
    rep stosb

    mSpr sprSun,7,7,66,6

    mov eax,camX
    shr eax,4
    xor edx,edx
    mov ecx,80
    div ecx
    mov ebx,edx
    mov spPtr,OFFSET sprCloud
    mov spW,14
    mov spH,5
    mov spY,6
    mov eax,12
    call DrawWrap
    mov spY,13
    mov eax,52
    call DrawWrap

    call DrawSpeedFx

    mov eax,camX
    shr eax,3
    xor edx,edx
    mov ecx,80
    div ecx
    mov ebx,edx
    mov spPtr,OFFSET sprWheel
    mov spW,11
    mov spH,13
    mov spY,22
    mov eax,34
    call DrawWrap

    mov hlTbl,OFFSET farTbl
    mov eax,camX
    shr eax,3
    mov hlScr,eax
    mov hlBase,36
    mov hlColor,3
    mov hlTopC,3
    call HillLayer

    mov eax,camX
    shr eax,2
    mov coastScr,eax
    call CoasterLayer

    mov hlTbl,OFFSET nearTbl
    mov eax,camX
    shr eax,1
    mov hlScr,eax
    mov hlBase,42
    mov hlColor,2
    mov hlTopC,10
    call HillLayer

    call DrawTrack
    ret
DrawWorld ENDP

; ===== Train: slope-following cars with riders and boost flame =====
SetFace PROC USES eax ebx ecx esi edi
    cld
    mov ebx,0
SF_l:
    mov eax,2
    sub eax,ebx
    add eax,faceIdx
    and eax,3
    imul eax,36
    mov esi,OFFSET facePre
    add esi,eax
    imul edi,ebx,36
    add edi,OFFSET facePix
    mov ecx,36
    rep movsb
    inc ebx
    cmp ebx,3
    jb SF_l
    ret
SetFace ENDP

CalcCar PROC USES eax ebx ecx edx
    mov eax,camX
    add eax,carX
    lea ebx,[eax+5]
    and ebx,511
    movzx ecx,trk[ebx]
    mov edx,pHgt
    sar edx,4
    sub ecx,edx
    add ecx,shake
    mov carBase,ecx
    lea ebx,[eax+11]
    and ebx,511
    movzx ecx,trk[ebx]
    mov ebx,eax
    and ebx,511
    movzx edx,trk[ebx]
    sub ecx,edx
    mov tilt,ecx
    ret
CalcCar ENDP

DrawCarCols PROC USES eax ebx ecx edx esi edi
    mov esi,spPtr
    mov ebx,0
DCC_c:
    mov eax,tilt
    mov ecx,ebx
    sub ecx,5
    imul eax,ecx
    cdq
    mov ecx,12
    idiv ecx
    add eax,carBase
    sub eax,5
    mov edi,eax
    mov ecx,0
DCC_r:
    cmp ecx,4
    jb DCC_b
    mov edx,wlPtr
    movzx eax,BYTE PTR [edx+ebx]
    jmp DCC_ch
DCC_b:
    imul edx,ecx,12
    add edx,ebx
    movzx eax,BYTE PTR [esi+edx]
DCC_ch:
    cmp al,'.'
    je DCC_n
    cmp al,'9'
    jbe DCC_d
    sub al,55
    jmp DCC_g
DCC_d:
    sub al,48
DCC_g:
    mov edx,edi
    add edx,ecx
    cmp edx,0
    jl DCC_n
    cmp edx,FBH
    jge DCC_n
    imul edx,FBW
    add edx,ebx
    add edx,carX
    cmp edx,0
    jl DCC_n
    cmp edx,FBW*FBH
    jge DCC_n
    mov fb[edx],al
DCC_n:
    inc ecx
    cmp ecx,5
    jb DCC_r
    inc ebx
    cmp ebx,12
    jb DCC_c
    ret
DrawCarCols ENDP

DrawCart PROC USES eax ebx ecx edx esi
    mov esi,0
DC_l:
    imul eax,esi,13
    add eax,LEADX
    mov carX,eax
    call CalcCar

    imul eax,esi,36
    add eax,OFFSET facePix
    mov spPtr,eax
    mov spW,6
    mov spH,6
    mov eax,carX
    add eax,3
    mov spX,eax
    mov eax,carBase
    sub eax,11
    add eax,shake
    mov spY,eax
    call DrawSpr

    mov eax,carTab[esi*4]
    mov spPtr,eax
    mov eax,OFFSET wheelA
    test frame,2
    jz DC_w
    mov eax,OFFSET wheelB
DC_w:
    mov wlPtr,eax
    call DrawCarCols

    cmp esi,2
    jae DC_nc
    mov eax,carBase
    sub eax,2
    imul eax,FBW
    add eax,carX
    add eax,12
    cmp eax,0
    jl DC_nc
    cmp eax,FBW*FBH
    jge DC_nc
    mov fb[eax],8
DC_nc:
    cmp esi,0
    jne DC_nf
    cmp boostT,0
    jle DC_nf
    mov eax,OFFSET sprFlameA
    test frame,1
    jz DC_f
    mov eax,OFFSET sprFlameB
DC_f:
    mov spPtr,eax
    mov spW,6
    mov spH,3
    mov spX,LEADX-6
    mov eax,tilt
    imul eax,-5
    cdq
    mov ecx,12
    idiv ecx
    add eax,carBase
    sub eax,4
    add eax,shake
    mov spY,eax
    call DrawSpr
DC_nf:
    inc esi
    cmp esi,3
    jb DC_l
    ret
DrawCart ENDP

DrawItems PROC USES eax ebx ecx edx
    mov ebx,0
DI_l:
    cmp itmOn[ebx],0
    je DI_n
    movzx ecx,itmT[ebx]
    mov eax,itmSprTab[ecx*4]
    mov spPtr,eax
    mov spW,5
    mov spH,5
    mov eax,itmC[ebx*4]
    sub eax,camX
    sub eax,2
    mov spX,eax
    mov eax,frame
    add eax,itmC[ebx*4]
    shr eax,2
    and eax,1
    mov edx,itmY[ebx*4]
    sub edx,2
    sub edx,eax
    add edx,shake
    mov spY,edx
    call DrawSpr
DI_n:
    inc ebx
    cmp ebx,NITM
    jb DI_l
    ret
DrawItems ENDP

; ===== Pickups, combo multiplier and obstacle smashing =====
Collect PROC USES eax ecx edx
    movzx ecx,itmT[ebx]
    mov itmOn[ebx],0
    inc nColl
    mov msgIdx,ecx
    mov msgT,22
    inc combo
    mov edx,multV
    cmp ecx,IT_COIN
    je CO_coin
    cmp ecx,IT_ORB
    je CO_orb
    cmp ecx,IT_GEM
    je CO_gem
    cmp ecx,IT_CLOCK
    je CO_clock
    cmp ecx,IT_HEART
    je CO_heart
    jmp CO_done
CO_heart:
    mov msgIdx,7
    cmp health,HP_MAX
    jge CO_hf
    inc health
CO_hf:
    add pScore,25
    mov msgVal,25
    jmp CO_done
CO_clock:
    add timeLeft,5
    cmp timeLeft,99
    jle CO_ck
    mov timeLeft,99
CO_ck:
    add pScore,20
    mov msgVal,20
    jmp CO_done
CO_coin:
    inc nCoins
    imul eax,edx,10
    add pScore,eax
    mov msgVal,eax
    add boostM,2
    jmp CO_cap
CO_orb:
    imul eax,edx,5
    add pScore,eax
    mov msgVal,eax
    add boostM,35
    jmp CO_cap
CO_gem:
    imul eax,edx,50
    add pScore,eax
    mov msgVal,eax
    add boostM,10
CO_cap:
    cmp boostM,100
    jle CO_done
    mov boostM,100
CO_done:
    mov eax,combo
    shr eax,4
    cmp eax,4
    jle CO_cmb
    mov eax,4
CO_cmb:
    mov multV,eax
    inc multV
    ret
Collect ENDP

ClearObs PROC USES eax
    mov itmOn[ebx],0
    imul eax,multV,30
    add pScore,eax
    mov msgVal,eax
    mov msgIdx,5
    mov msgT,22
    inc combo
    ret
ClearObs ENDP

ObstacleCrash PROC
    dec health
    mov shake,3
    mov invuln,HITINV
    cmp health,0
    jg OC_d
    mov health,0
    mov alive,0
    mov crashKind,1
OC_d:
    ret
ObstacleCrash ENDP

UpdateItems PROC USES eax ebx ecx edx
    mov carX,FRONTX
    call CalcCar
    mov ebx,0
UI_l:
    cmp itmOn[ebx],0
    je UI_n
    mov eax,itmC[ebx*4]
    sub eax,camX
    cmp eax,-10
    jg UI_a
    mov itmOn[ebx],0
    jmp UI_n
UI_a:
    cmp eax,FRONTX+1
    jl UI_n
    cmp eax,FRONTX+11
    jg UI_n
    mov edx,itmY[ebx*4]
    mov ecx,carBase
    sub ecx,6
    sub edx,ecx
    jge UI_b
    neg edx
UI_b:
    cmp edx,8
    jg UI_n
    cmp itmT[ebx],IT_OBS
    jne UI_collect
    cmp pHgt,0
    jg UI_clr
    cmp boostT,0
    jg UI_clr
    cmp invuln,0
    jg UI_n
    call ObstacleCrash
    mov itmOn[ebx],0
    jmp UI_n
UI_clr:
    call ClearObs
    jmp UI_n
UI_collect:
    call Collect
UI_n:
    inc ebx
    cmp ebx,NITM
    jb UI_l
    ret
UpdateItems ENDP

; ===== Input: jump buffer, boost toggle, pause, speed control =====
DoJump PROC
    cmp alive,0
    je J1
    cmp pHgt,0
    jne JAir
    mov pVel,VJUMP
    ret
JAir:
    mov pBuf,5
J1:
    ret
DoJump ENDP

DoBoost PROC
    cmp alive,0
    je DB_d
    cmp boostT,0
    jg DB_off
    cmp boostM,BOOSTCOST
    jl DB_d
    mov boostT,1
    ret
DB_off:
    mov boostT,0
    mov invuln,CRASHINV
DB_d:
    ret
DoBoost ENDP

PauseGame PROC USES eax esi
    mBox 30,12,49,25,1,14
    call Convert
    mTxt 37,13,aPanY,"PAUSED"
    mTxt 32,15,aPanC,"Press P to resume"
    call Flush
PW:
    call ReadChar
    cmp al,'p'
    je PD
    cmp al,'P'
    jne PW
PD:
    call GetMseconds
    mov lastMs,eax
    ret
PauseGame ENDP

HandleKeys PROC USES ebx edx
    mov brakeOn,0
    mov accelOn,0
KL:
    call ReadKey
    jz KD
    cmp al,27
    je KEsc
    cmp al,'p'
    je KP
    cmp al,'P'
    je KP
    cmp al,' '
    je KJ
    cmp al,'w'
    je KJ
    cmp al,'W'
    je KJ
    cmp al,'b'
    je KB
    cmp al,'B'
    je KB
    cmp al,'a'
    je KBrake
    cmp al,'A'
    je KBrake
    cmp al,'d'
    je KAccel
    cmp al,'D'
    je KAccel
    cmp dx,26h
    je KAccel
    cmp dx,28h
    je KBrake
    cmp dx,25h
    je KBrake
    cmp dx,27h
    je KAccel
    jmp KL
KP:
    call PauseGame
    jmp KL
KJ:
    call DoJump
    jmp KL
KB:
    call DoBoost
    jmp KL
KBrake:
    mov brakeOn,1
    jmp KL
KAccel:
    mov accelOn,1
    jmp KL
KD:
    mov eax,0
    ret
KEsc:
    mov eax,1
    ret
HandleKeys ENDP

; ===== Physics: jump, gravity, slope speed, boost, drop rush, checkpoints =====
UpdatePlayer PROC USES eax ebx ecx edx
    cmp pBuf,0
    jle UP_nb
    dec pBuf
    cmp pHgt,0
    jne UP_nb
    mov pVel,VJUMP
    mov pBuf,0
UP_nb:
    mov eax,pVel
    add pHgt,eax
    sub pVel,GRAV
    cmp pHgt,0
    jg UP_h
    cmp pVel,-10
    jg UP_land_ok
    mov shake,2
UP_land_ok:
    mov pHgt,0
    mov pVel,0
UP_h:
    cmp brakeOn,0
    je UP_nbk
    sub cruise,BRAKE_AMT
    cmp cruise,CRMIN
    jge UP_nbk
    mov cruise,CRMIN
UP_nbk:
    cmp accelOn,0
    je UP_nac
    add cruise,ACCEL_AMT
    cmp cruise,CRMAX
    jle UP_nac
    mov cruise,CRMAX
UP_nac:
    mov eax,camX
    add eax,LEADX+18
    lea ebx,[eax+3]
    and ebx,511
    movzx ecx,trk[ebx]
    lea ebx,[eax-3]
    and ebx,511
    movzx edx,trk[ebx]
    sub ecx,edx
    imul eax,ecx,5
    cmp eax,32
    jle UP_s1
    mov eax,32
UP_s1:
    cmp eax,-14
    jge UP_s2
    mov eax,-14
UP_s2:
    mov rush,0
    cmp eax,14
    jl UP_nr
    mov rush,1
    add pScore,2
UP_nr:
    add eax,cruise
    cmp boostT,0
    jle UP_nbst
    dec boostM
    jg UP_bok
    mov boostM,0
    mov boostT,0
    mov invuln,CRASHINV
UP_bok:
    add eax,25
UP_nbst:
    cmp eax,VMAX
    jle UP_t1
    mov eax,VMAX
UP_t1:
    cmp eax,VMIN
    jge UP_t2
    mov eax,VMIN
UP_t2:
    sub eax,vel
    jz UP_vd
    mov ebx,eax
    sar ebx,2
    jnz UP_st
    mov ebx,1
UP_st:
    add vel,ebx
UP_vd:
    cmp invuln,0
    jle UP_move
    dec invuln
UP_move:
    mov eax,posFP
    add eax,vel
    mov posFP,eax
    shr eax,4
    mov camX,eax
    shr eax,3
    mov dist,eax
    cmp eax,nextCp
    jb UP_nocp
    add nextCp,CP_DIST
    add timeLeft,6
    cmp timeLeft,99
    jle UP_cpok
    mov timeLeft,99
UP_cpok:
    mov msgIdx,6
    mov msgT,30
UP_nocp:
    mov edx,multV
    test frame,1
    jnz UP_end
    add pScore,edx
UP_end:
    cmp shake,0
    jle UP_nshk
    dec shake
UP_nshk:
    ret
UpdatePlayer ENDP

; ===== Countdown timer and high score tracking =====
UpdateTimer PROC USES eax ebx
    call GetMseconds
    mov ebx,eax
    sub eax,lastMs
    cmp firstTick,0
    je UT_std
    cmp eax,2000
    jb UT_d
    mov firstTick,0
    mov lastMs,ebx
    dec timeLeft
    jmp UT_check
UT_std:
    cmp eax,1000
    jb UT_d
    mov lastMs,ebx
    dec timeLeft
UT_check:
    jg UT_d
    mov timeLeft,0
    mov alive,0
    mov crashKind,2
UT_d:
    ret
UpdateTimer ENDP

SaveIfBest PROC USES eax
    mov eax,pScore
    cmp eax,hiScore
    jbe SBD
    mov hiScore,eax
    mov newHi,1
    call SaveHigh
SBD:
    ret
SaveIfBest ENDP

; ===== Game flow: init, 3-2-1 countdown, main loop =====
InitGame PROC
    mov frame,0
    mov posFP,0
    mov camX,0
    mov vel,52
    mov cruise,52
    mov rush,0
    mov dist,0
    mov nextCp,CP_DIST
    mov multV,1
    mov boostM,40
    mov boostT,0
    mov invuln,0
    mov health,HP_MAX
    mov timeLeft,60
    mov pHgt,0
    mov pVel,0
    mov pBuf,0
    mov pScore,0
    mov nColl,0
    mov nCoins,0
    mov combo,0
    mov msgT,0
    mov overCnt,0
    mov newHi,0
    mov alive,1
    mov shake,0
    mov crashKind,0
    mov firstTick,1
    call SetFace
    call InitTrack
    ret
InitGame ENDP

Countdown PROC USES eax ebx esi
    mov cdNum,3
CD1:
    mov cdTick,0
CD2:
    inc frame
    call DrawWorld
    call DrawCart
    mBox 31,12,48,29,1,14
    mov ebx,cdNum
    dec ebx
    mov eax,digTab[ebx*4]
    mov spPtr,eax
    mov spW,5
    mov spH,7
    mov spX,38
    mov spY,17
    call DrawSpr
    call Convert
    call DrawHUD
    mTxt 35,7,aPanY,"GET READY"
    mTxt 33,12,aPanC,"SPACE/W = HOP"
    mTxt 32,13,aPanC,"UP/DOWN = SPEED"
    mTxt 33,14,aPanC,"B = BOOST ON/OFF"
    call Flush
    mov eax,60
    call Delay
    inc cdTick
    cmp cdTick,12
    jb CD2
    dec cdNum
    jnz CD1
    mov frame,0
    ret
Countdown ENDP

PlayGame PROC
    call InitGame
    call Countdown
    call GetMseconds
    mov lastMs,eax
GL:
    inc frame
    call HandleKeys
    cmp eax,1
    je GQuit
    cmp alive,0
    jne Running
    inc overCnt
    cmp overCnt,28
    jae GEnd
    jmp Render
Running:
    call UpdatePlayer
    call EnsureGen
    call UpdateItems
    call UpdateTimer
Render:
    call DrawWorld
    call DrawItems
    call DrawCart
    call Convert
    call DrawHUD
    call Flush
    mov eax,FRAME_MS
    call Delay
    jmp GL
GEnd:
    call GameOver
    ret
GQuit:
    call SaveIfBest
    mov eax,2
    ret
PlayGame ENDP

; ===== HUD: score, time, speed bar, boost bar, messages, banners =====
DrawHUD PROC USES eax ebx ecx edx esi edi
    mov ecx,80
    mov edi,0
DH_bar:
    mov bufCh[edi],196
    mov ax,aHudD
    cmp edi,0
    jne DH_b1
    mov ax,aHudY
DH_b1:
    mov bufAt[edi*2],ax
    inc edi
    dec ecx
    jnz DH_bar

    mTxt 1,0,aHudY,"SCORE"
    mNum 7,0,aHud,pScore

    mTxt 16,0,aHudY,"TIME"
    mov tX,21
    mov tY,0
    mov tA,aHud
    cmp timeLeft,10
    jg HU_t
    mov tA,aHudR
HU_t:
    mov eax,timeLeft
    call PutNum

    mTxt 25,0,aHudY,"SPD"
    mov ecx,0
HU_spd:
    mov ebx,29
    add ebx,ecx
    mov eax,vel
    imul eax,ecx
    cdq
    mov edi,10
    idiv edi
    cmp eax,10
    jl HU_spd_off
    mov bufCh[ebx],219
    mov ax,aHudG
    cmp ecx,4
    jl HU_sc
    mov ax,aHudY
    cmp ecx,7
    jl HU_sc
    mov ax,aHudR
HU_sc:
    mov bufAt[ebx*2],ax
    jmp HU_spd_n
HU_spd_off:
    mov bufCh[ebx],176
    mov ax,aHudD
    mov bufAt[ebx*2],ax
HU_spd_n:
    inc ecx
    cmp ecx,10
    jb HU_spd

    mov edx,aHudD
    cmp boostM,BOOSTCOST
    jl HU_bl
    mov edx,aHudY
HU_bl:
    mTxt 40,0,edx,"BOOST"
    mov edx,aHudB
    cmp boostT,0
    jle HU_bc
    mov edx,aHudY
HU_bc:
    mov ecx,0
HU_bar:
    mov ebx,46
    add ebx,ecx
    imul eax,ecx,10
    add eax,5
    cmp boostM,eax
    jl HU_be
    mov bufCh[ebx],219
    mov bufAt[ebx*2],dx
    jmp HU_bn
HU_be:
    mov bufCh[ebx],176
    mov WORD PTR bufAt[ebx*2],087h
HU_bn:
    inc ecx
    cmp ecx,10
    jb HU_bar

    mTxt 58,0,aHudY,"x"
    mNum 60,0,aHud,multV
    mTxt 63,0,aHudY,"BEST"
    mNum 68,0,aHud,hiScore
    mTxt 66,1,aHudY,"DIST"
    mNum 71,1,aHud,dist
    mTxt 18,1,aHudY,"COINS"
    mNum 24,1,aHud,nCoins
    mTxt 32,1,aHudY,"CHG"
    mNum 36,1,aHud,boostM
    mTxt 44,1,aHudY,"HP"
    mov ecx,0
HU_hp:
    mov ebx,127
    add ebx,ecx
    mov bufCh[ebx],3
    mov ax,aHudR
    cmp ecx,health
    jl HU_hc
    mov ax,aHudD
HU_hc:
    mov bufAt[ebx*2],ax
    inc ecx
    cmp ecx,HP_MAX
    jb HU_hp
    mTxt 1,24,aHudD," SPACE/W=HOP   UP/D=ACCEL   DOWN/A=BRAKE   B=BOOST ON/OFF   P=PAUSE   ESC=MENU"

    cmp msgT,0
    jle HU_nm
    dec msgT
    mov eax,msgIdx
    cmp eax,0
    je HU_m0
    cmp eax,1
    je HU_m1
    cmp eax,2
    je HU_m2
    cmp eax,3
    je HU_m3
    cmp eax,5
    je HU_m5
    cmp eax,6
    je HU_m6
    cmp eax,7
    je HU_m7
    jmp HU_nm
HU_m0:
    mTxt 37,3,aPanY," COIN "
    jmp HU_mn
HU_m1:
    mTxt 37,3,aPanC," BOOST ORB "
    jmp HU_mn
HU_m2:
    mTxt 37,3,aPanG," GEM! "
    jmp HU_mn
HU_m3:
    mTxt 36,3,aPanY," +5 SEC "
    jmp HU_nm
HU_m5:
    mTxt 36,3,aPanG," CLEARED "
    jmp HU_mn
HU_m6:
    mTxt 30,3,aPanG," CHECKPOINT +6 SEC "
    jmp HU_nm
HU_m7:
    mTxt 36,3,aPanR," +1 HEART "
    jmp HU_mn
HU_mn:
    mTxt 33,3,aPanY,"+"
    mNum 34,3,aPan,msgVal
HU_nm:
    cmp rush,0
    je HU_nr
    cmp alive,0
    je HU_nr
    mTxt 33,2,aPanR," DROP RUSH x2 "
HU_nr:
    cmp alive,0
    jne HU_done
    test frame,8
    jnz HU_done
    mov eax,crashKind
    cmp eax,1
    je HU_crash_obs
    mTxt 34,9,aCrash," TIME UP! "
    jmp HU_done
HU_crash_obs:
    mTxt 31,9,aCrash," OBSTACLE HIT! "
HU_done:
    cmp invuln,0
    jle HU_inv
    test frame,4
    jz HU_inv
    mTxt 1,1,aHudB,"INVULNERABLE"
HU_inv:
    ret
DrawHUD ENDP

; ===== Menu: animated title, rider selection =====
MenuText PROC USES eax esi
    mTxt 27,4,aPanY,"ROLLER  COASTER  RUSH"
    mTxt 22,6,aPanC,"Hills so high, valleys so deep"
    mTxt 22,7,aPanD,"Ride fast. Brake smart. Beat the clock."
    mTxt 22,13,aPanY,"ENTER"
    mTxt 31,13,aPan,"Start the ride"
    mTxt 22,14,aPanY,"LEFT / RIGHT"
    mTxt 36,14,aPan,"Change rider"
    mTxt 22,15,aPanY,"ESC"
    mTxt 31,15,aPan,"Exit"
    mTxt 22,17,aPanD,"Rider:"
    mTxt 29,17,aPanY,"<"
    mov eax,faceIdx
    inc eax
    mNum 31,17,aPan,eax
    mTxt 33,17,aPanD,"of 4"
    mTxt 38,17,aPanY,">"
    mTxt 22,19,aPanD,"Best score"
    mNum 33,19,aPanY,hiScore
    mTxt 22,21,aPanD,"Controls"
    mTxt 22,22,aPan,"SPACE/W = HOP    UP/D = ACCEL"
    mTxt 22,23,aPan,"DOWN/A = BRAKE    B = BOOST ON/OFF    P = PAUSE"
    ret
MenuText ENDP

MenuScreen PROC
    mov vel,42
    mov frame,0
    mov pHgt,0
    mov posFP,0
    mov camX,0
    mov shake,0
    call InitTrack
ML:
    inc frame
    add posFP,48
    mov eax,posFP
    shr eax,4
    mov camX,eax
    call EnsureGen
    call DrawWorld
    mBox 10,4,69,17,1,14
    mBox 18,22,61,43,1,14
    call SetFace
    mSpr facePix+72,6,6,48,32
    mSpr carBody0,12,4,45,38
    mov eax,OFFSET wheelA
    test frame,2
    jz MC
    mov eax,OFFSET wheelB
MC:
    mov spPtr,eax
    mov spW,12
    mov spH,1
    mov spX,45
    mov spY,42
    call DrawSpr
    call Convert
    call MenuText
    call Flush
    mov eax,FRAME_MS
    call Delay
    call ReadKey
    jz ML
    cmp al,13
    je MStart
    cmp al,27
    je MExit
    cmp dx,25h
    je MPrev
    cmp dx,27h
    je MNext
    jmp ML
MPrev:
    dec faceIdx
    jns ML
    mov faceIdx,NFACES-1
    jmp ML
MNext:
    inc faceIdx
    cmp faceIdx,NFACES
    jb ML
    mov faceIdx,0
    jmp ML
MStart:
    mov eax,1
    ret
MExit:
    mov eax,0
    ret
MenuScreen ENDP

; ===== Game over screen =====
GameOver PROC USES ebx ecx edx esi
    call SaveIfBest
    mBox 20,9,59,34,1,12
    call Convert
    mTxt 35,5,aPanR,"RIDE  OVER"
    mTxt 28,7,aPanY,"SCORE"
    mNum 42,7,aPan,pScore
    mTxt 28,8,aPanD,"BEST"
    mNum 42,8,aPan,hiScore
    mTxt 28,9,aPanD,"PICKUPS"
    mNum 42,9,aPan,nColl
    mTxt 28,10,aPanD,"COINS"
    mNum 42,10,aPan,nCoins
    mTxt 28,11,aPanD,"DISTANCE"
    mNum 42,11,aPan,dist
    cmp newHi,1
    jne GO1
    mTxt 31,12,aPanG,"NEW HIGH SCORE!"
GO1:
    mTxt 28,14,aPanY,"ENTER"
    mTxt 36,14,aPan,"Play again"
    mTxt 28,15,aPanY,"M"
    mTxt 36,15,aPan,"Main menu"
    mTxt 28,16,aPanY,"ESC"
    mTxt 36,16,aPan,"Exit game"
    call Flush
    mov eax,500
    call Delay
GD:
    call ReadKey
    jnz GD
GW:
    call ReadChar
    cmp al,13
    je GAgain
    cmp al,'m'
    je GMenu
    cmp al,'M'
    je GMenu
    cmp al,27
    jne GW
    mov eax,0
    ret
GAgain:
    mov eax,1
    ret
GMenu:
    mov eax,2
    ret
GameOver ENDP

; ===== High score file I/O =====
LoadHigh PROC USES eax ecx edx
    mov edx,OFFSET hiFile
    call OpenInputFile
    cmp eax,INVALID_HANDLE_VALUE
    je LHDone
    mov fileHandle,eax
    mov edx,OFFSET hiScore
    mov ecx,4
    call ReadFromFile
    jc LHBad
    cmp hiScore,9999999
    jbe LHClose
LHBad:
    mov hiScore,0
LHClose:
    mov eax,fileHandle
    call CloseFile
LHDone:
    ret
LoadHigh ENDP

SaveHigh PROC USES eax ecx edx
    mov edx,OFFSET hiFile
    call CreateOutputFile
    cmp eax,INVALID_HANDLE_VALUE
    je SHDone
    mov fileHandle,eax
    mov edx,OFFSET hiScore
    mov ecx,4
    call WriteToFile
    mov eax,fileHandle
    call CloseFile
SHDone:
    ret
SaveHigh ENDP

END main