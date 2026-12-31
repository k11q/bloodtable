#!/usr/bin/env python3
"""Asks the real Vim what keys do, and writes that as test data: packages/codeedit/src/vim_cases.blood.

Run it from the root of the repository after adding cases here: python3 packages/codeedit/vim_cases.py
Each case is a text with | at the caret, and keys. Those on which this editor differs on purpose do not belong here.
"""
import json, os, re, subprocess, tempfile

VIM = "/usr/bin/vim"
OUT = "packages/codeedit/src/vim_cases.blood"
SET = "set ai et sw=4 ts=4 bs=indent,eol,start nojs ww=b,s wrapscan noic nohls sel=inclusive ul=1000 nrformats= report=9999"

# Texts and carets, each with many keys.
WORDS = ["foo.bar  baz_1, (qux)\n\n  end;", "a", "", "one", "  x y  ", "a  b\n   \nc", "select a.id, b.name\nfrom a join b;"]
MOTIONS = "h l j k w W b B e E ge gE 0 ^ $ _ g_ G gg { } % + - 5| 3l 2h 2w 3w 2W 2b 3b 2B 2e 3e 2E 2ge 2gE 2j 2k 2$ 2G 1G 2_ 9l 9j 9k 99w 99b fa Fa ta Ta fb; tb; Fb, 2fa 2ta".split()

SQL = "select id,\n    name, 'it is'\nfrom users u\nwhere (a = 1 and\n       b in (1, 2))\n\norder by id;"
OPERATORS = """dw dW db de dE dge d0 d^ d$ dd dj dk d2w 2dw d3w 2dd 3dd dG dgg d} d{ d% df, dt, dF, dT, dh dl d2l dfz x 3x X 2X D 2D
cwX<Esc> cWX<Esc> ceX<Esc> cbX<Esc> c$X<Esc> CX<Esc> ccX<Esc> SX<Esc> 2ccX<Esc> cjX<Esc> c2wX<Esc> c0X<Esc> ct,X<Esc> sX<Esc> 3sX<Esc> cgeX<Esc> c}X<Esc> cGX<Esc>
yyp yyP yyjp yyjP ywP yw$p yep y$P yjP ykP yjjp y0P yGP yGG yG yk y{ yb ybP yfa y2wP 2yyP 3yyp ddp ddP dwP dw$p dep xp xP Xp 2p yy2p yy3P yw3P yl5p dd2p yygp yygP ywgp ywgP
>> << 2>> >j >k >G >> 3>> >}
guu gUU g~~ guw gUw g~w gUe gU$ gUj guj gUiw g~iw gUG g~b gUap gUk
J 2J 3J gJ 3gJ J. ~ 3~ 20~ ~~ rX 3rX rXl 99rX
ix<Esc> ax<Esc> Ix<Esc> Ax<Esc> ox<Esc> Ox<Esc> 3ix<Esc> 3ax<Esc> 2ox<Esc> 2Ox<Esc> 3Ax<Esc> ixy<Esc>. Ax<Esc>j. ox<Esc>. o<Esc> O<Esc> i<Esc> a<Esc> ixyz<BS><BS>w<Esc> ixyz<BS><BS>w<Esc>. ione<Space>two<C-w>x<Esc> ione<Space>two<C-u>x<Esc> i<C-t>x<Esc> ox<CR>y<Esc>.
Rxyz<Esc> Rxyz<BS><BS>w<Esc> 2Rxy<Esc> Rxy<Esc>w. R<Esc>
diw daw diW daW d2iw d2aw d3aw ciwX<Esc> cawX<Esc> yiwP dip dap cipX<Esc> capX<Esc> yipP yapP d2ap di( da( di) dib dab ci(X<Esc> ca(X<Esc> d2i( di' da' ci'X<Esc> ca'X<Esc> yi(P yi'P di[ di{
xu xxu xx2u xuu ddu dwu ddjddu dapu 3xu ihi<Esc>u ohi<Esc>u Ohi<Esc>u cwhi<Esc>u ccX<Esc>u ypu yyppu Ju J.u >>u >ju guuu gUju rXu Rxyz<Esc>u xu<C-r> ddu<C-r> dwu<C-r> xxuu<C-r><C-r> ohi<Esc>u<C-r> xxxuu<C-r> dGu dGu<C-r> xjxu xjxuu ix<Esc>aw<Esc>u
x. x.. 3x. x3. dw. dw.. dd. 2dd. d2w. dd2. cwX<Esc>w. cwX<Esc>j0. ccX<Esc>j. A;<Esc>j. A;<Esc>jj. >>. >>.. >>j. ~. rXl. J.. gUww. daw. diw. ciwX<Esc>jb. yyp. ddp. sX<Esc>. D. xp. xpu. I-<Space><Esc>j. dt,. ct,X<Esc>;.
vd vld vjd v$d vwd vey vjy v3lx vbd vGd vggd viwd vawd viwcX<Esc> vcX<Esc> vjcX<Esc> vwrX vjrX v$rX vjJ vJ vgJ vj3J vu vwU vwgu vw~ vjU vj> v> vj2> vj< v$y v$yP vjX vjD vjY vjC1<Esc> vjs1<Esc> vjR1<Esc> vwyP vwyvp yiwwviwp yiwwviwP yyjvp yyjVp yiwjVp yyjVP vwo vwod vwohd vjohd vip vipd vapd vi(d va(d vi(y v2i(d vi'd va'd vib vawawd viwiwd viwawd v<Esc> vw<Esc> vjv vjV vVd vj<Esc>gvd vw<Esc>jgvd
Vd Vjd VjyP VjJ V> Vj> Vj< V2> VGd VcX<Esc> VjcX<Esc> VjrX VU VjU Vjy Vky Vkd Vy VyP Vyp Vip Vipd Vjo Vjod Vj>. Vjd. VjUj. vwd. vjd. vwUw. vjcX<Esc>. V>.. viwcX<Esc>w.
<C-v>jd <C-v>jld <C-v>j$d <C-v>jly <C-v>jlyP <C-v>jlyp <C-v>jly$p <C-v>jrX <C-v>jlrX <C-v>jU <C-v>jl~ <C-v>jIX<Esc> <C-v>jAX<Esc> <C-v>jlAX<Esc> <C-v>j$AX<Esc> <C-v>jcX<Esc> <C-v>jlcX<Esc> <C-v>jlsX<Esc> <C-v>jD <C-v>jCX<Esc> <C-v>jjIX<Esc> <C-v>jjA;<Esc> <C-v>jo <C-v>jlO <C-v>jld. <C-v>jIX<Esc>u <C-v>jldu <C-v>jIX<Esc>j. <C-v>jlgvd <C-v>jX <C-v>jY <C-v>jlY <C-v>jlYP
qaxjq@a qadwq2@a qa0x+q@a qaA;<Esc>jq@a qacwX<Esc>wq@a@@ qa0iab<Esc>jq3@a qaxq@au qaddq@a. qaxjqu
"ayyj"ap "ayw"aP "ayyj"Ayy"ap "aywj"Ayw"aP "bdd"bP "ayw"add"aP yy"_ddP yyjdd"0P ddjdd"1P ddjdd"2P xj"-p dwj"-P "add"ap "aD"ap
majjx`ax majj'ax majd'a majjd`a majyyjj'ap mawd`a xj`.x xjj'.x ihi<Esc>0`^x Gx''x Gx``x yjj`[x yw$`]x mzggd'z majjy'aP
""".split()

FINDS = """/a<CR> /a<CR>n /a<CR>nn /a<CR>N /name<CR>x d/name<CR> c/name<CR>X<Esc> y/from<CR>P ?a<CR> ?a<CR>n ?a<CR>N d?id<CR> * *x *n # #n #x *N /id<CR>x. d/a<CR>. /zzz<CR>x 2/a<CR> /b¤in<CR> /^from<CR> /;$<CR> /\\<a\\><CR> /[0-9]<CR>n /i[ds]<CR>n /a\\|b<CR>nn /a\\+<CR> /u\\?s<CR>n /\\d<CR>n /\\cSELECT<CR> /\\v(id\\|name)<CR>n v/name<CR>d V/from<CR>d v*d v/zzz<CR>d
:2<CR> :$<CR> :1<CR>x :3<CR>dd :d<CR> :2d<CR> :2,3d<CR> :%d<CR> :.,$d<CR> :.,+1d<CR> :2,$d<CR> :$d<CR> :2y<CR>P :2,3y<CR>P :j<CR> :2,4j<CR> :j!<CR> :><CR> :2,3><CR> :2<<CR> :>><CR> :2,3>><CR> :m$<CR> :m0<CR> :2m0<CR> :3m1<CR> :t.<CR> :t0<CR> :2,3t$<CR> :2,3m0<CR> :co1<CR> :m+1<CR> :m-2<CR> :-1<CR> :+2<CR> :+<CR> :/from/<CR> :/from/d<CR> :?from?<CR> :/from/+1d<CR> :.,/where/d<CR> :'ad<CR> maj:'a,.d<CR> Vj:d<CR> Vj:><CR> :3,2<CR>
:s/a/X/<CR> :s/a/X/g<CR> :%s/a/X/<CR> :%s/a/X/g<CR> :2,3s/a/X/g<CR> :%s/zzz/X/<CR> :%s/zzz/X/e<CR>x :s/\\w\\+/<&>/<CR> :s/\\w\\+/<&>/g<CR> :%s/\\(\\w\\+\\)/\\1\\1/g<CR> :%s/^/--¤/<CR> :%s/$/;/<CR> :%s/,/,\\r/g<CR> :1,3s/\\n/¤/<CR> :%s/\\s\\+$//e<CR> :%s/\\s\\+/¤/g<CR> :%s/\\w\\+/\\u&/g<CR> :%s/\\w\\+/\\U&/<CR> :%s/\\v(\\w+)¤(\\w+)/\\2¤\\1/<CR> :%s#a#/#g<CR> :%s/a/\\//g<CR> :%s/A/x/i<CR> :%s/A/x/gi<CR> :s/a/X/<CR>j&  :s/a/X/<CR>j:s<CR> :s/a/X/g<CR>j:&&<CR> :s/a/X/g<CR>j:&<CR> :s/a/X/<CR>u :%s/a/X/g<CR>u :%s/a//g<CR> :%s/x*/-/g<CR> :%s/a\\|b/X/g<CR> :%s/\\<a\\>/X/g<CR> :%s/a\\zs\\w/X/g<CR> :%s/a\\ze\\w/X/g<CR> :s/a/X/<CR>:%&&<CR> :s/a/X/<CR>g& /a<CR>:%s//X/g<CR> :%s/[aeiou]//g<CR> :%s/\\(a\\).*\\1/X/<CR> :%s/./X/3<CR> :%s/a\\{-1,}/X/<CR> :%s/n\\{1,2}/X/g<CR> :%s/\\L/_/g<CR>k :%s/e/\\n/<CR>x""".split()
FINDS = [k.replace("¤", " ") for k in FINDS if "\\n/<CR>x" not in k and "\\L/_" not in k]

OTHERS = [
    ("fn(a, (b, c), |d)", "di( da( ci(X<Esc> % d% [( d[( ]) d]) vi(d vi(i(d va(d yi(P"),
    ("fn(a, (b|, c), d)", "di( da( d2i( d2a( % d% [( 2[( ]) 2]) vi(i(d vi(a(d va(a(d dib v2i(d"),
    ("a (\n  b|\n  c\n) d", "di( da( ci(X<Esc> vi(d vi( yi(P di) >i( % dip"),
    ("a (|b\n) d", "di( da( ci(X<Esc> vi(d"),
    ("a {\n  |b\n}\n", "di{ da{ diB ci{X<Esc> dap"),
    ("x[1|2] <a|b>".replace("<a|b>", "<ab>"), "di[ da[ ci]X<Esc> di< "),
    ("a |<b> c", "di< da> di> %"),
    ("say \"on|e\" 'two' `three`", "di\" da\" ci\"X<Esc> vi\"d va\"d di' da' di` da` yi\"P"),
    ("|say \"one\"  and 'two'", "di\" da\" ci'X<Esc> da'"),
    ("x = 'a|' + 'b'", "di' da' ci'X<Esc>"),
    ("one\n\n\ntwo\ntwo|b\n\nthree\n", "dip dap yipP d} d{ } { 2} 2{ dd vipd vapd d2ip d2ap c}X<Esc> yapP V}d v{d >ip"),
    ("one\n|\n\ntwo\n\n", "dip dap } { dd J x D C1<Esc> cwX<Esc> dw w b e ge d} yyp daw diw ix<Esc> ~ vd vjd"),
    ("  indented |line\n    more\n", "ox<Esc> Ox<Esc> ccX<Esc> SX<Esc> cjX<Esc> o<Esc> I-<Esc> 0x ^x a<CR>x<Esc> J kJ jJ d^ d0 I<CR><Esc> Vc1<Esc> o<Esc>x<Esc> A<CR>y<Esc> A<CR><Esc>"),
    ("a |b)\n  )c\nd ", "J 3J jJ gJ jgJ"),
    ("héé |wörld 日本語 x\nzwei", "x X dw w b e ge $ rü ~ gUiw diw daw p yiwP $x fx tx f日 jk$ ylp vlx v$d D ixö<Esc> xp cwß<Esc> R日本<Esc> d$ 3l 2x"),
    ("日|本語\nabcdef", "j jx l lj $j <C-v>jd <C-v>jlx x"),
    ("abcdef\n|x\nabcdef", "k j lj $k $j $jj <C-v>jd k$jj k$jjx k3ljj k3ljjx"),
    ("aXbXcX|d", "FX 2FX TX TX; TX, FX; FX;, dFX dTX 3FX 4FX cFX1<Esc> FXx;. 0fX;x 0tX;x 0tX; 0tX, 0fX2; 0dtX. 0dfX;"),
    ("|a.b..c  d-e", "w ww www wwww e ee eee W E dw d2w d3w cwx<Esc> dW de dE $b $B $bb $ge $gE $dge $db"),
    ("word|", "dw daw diw x dl cwx<Esc> xx xp p yyp de"),
    ("a b\n|  c d", "db dge b ge d^ d0 kdw kd2w kd3w kd4w kwdw k$dw bdw dk kdj hx"),
    ("one two\n|three\n  four", "dj dk jdk jddk ddp kddjp jdd jddu jddp yyjp Vjdp kVd. >> >>. 2>>u >j. ddu ddku ddkku jddku kyypu yyPu yyju 2ddu jdkdu kddddu kdjuu kxjxkuu wxuj xjxjxuuu xjxjxuuu<C-r><C-r>"),
    ("1\n2\n|3\n4\n5\n6\n7\n8", "2j 9j 2k 9k dj d2j 3dd 9dd 2dk >2j 3>> 3J 9J 3yyP 3yyGp 25% 50% 100% d2G dgg dG :4,6d<CR> :2,4m6<CR> :6,7m1<CR> :2,4t.<CR> 2yyjP. ddjp. V2j> v2jd V2kd V2jd. :.,.+2d<CR>u :1,3j<CR>u 2ddjdd\"1p 2ddjdd\"2p"),
    ("a\n\n\nb|\nc", "gg gg} gg}} {d} dgg vggd dap dip {dap {dip"),
    ("{ a { b| } c }", "di{ d2i{ d2a{ [{ 2[{ ]} 2]} % da{ [{% [{d%"),
    ("|aa aa aa", "/aa<CR> n *x *n 2*x #x /a<CR>n ?aa<CR> :s/aa/b/2<CR> cwb<Esc>w.w. cwb<Esc>u cwb<Esc>w.uu"),
    ("select |a\nselect b\nselect c", "qq0dwjq2@q qqIx<Esc>jq@q@@ qqA,<Esc>jq2@qu qqyyjpq@q <C-v>jjIx<Esc> 0<C-v>jjexu 0<C-v>jjecX<Esc> 0<C-v>jje~ <C-v>jj$A,<Esc> 0<C-v>jjeyP 0<C-v>jjey$p 0<C-v>jjdp 0<C-v>jjIx<Esc>. 0<C-v>jx2jp"),
    ("ab\n|\nabcd", "k<C-v>jjIx<Esc> k<C-v>jjAx<Esc> k<C-v>jj$Ax<Esc> kl<C-v>jjIx<Esc> kl<C-v>jjAx<Esc> kl<C-v>jjd k<C-v>jjrx k<C-v>jj$d kl<C-v>jjcx<Esc> k<C-v>jjyp k<C-v>jjyjp k<C-v>jj>"),
    ("abc|", "a<C-o>0x<Esc> i<C-o>$x<Esc> a<C-o>Dx<Esc> a<C-o>hx<Esc> ix<Left>y<Esc> ix<Left>y<Esc>. ix<Left>y<Esc>u ix<Left>y<Esc>uu 3ix<Left>y<Esc> ix<Home>y<Esc>x"),
    ("a b| c d", "\"add\"aP xu. xhu xlu x0u dwu. ix<Esc>hu ax<Esc>0u Ax<Esc>0u<C-r> Ax<Esc>0uu Ix<Esc>$u ylvp ywvp ywVp yyvp yyvP vyp vlyp vly3p v3> v> ylviwpu"),
    ("1 2 3\n4 5 6|", "dkP ykP yykP yykp dkp vky vkyP v0d v0y vggy V0d dgep dbP dbp yb yBP y0 y^ ygg yk"),
    ("(a)|", "% %% F(% d% v%d y%P %d% c%X<Esc> %x"),
    ("x |== y -- z", "r<CR> 2r<CR> w W e E b dw daw diw yiwP ciwX<Esc> f-; $F- vaw vawd 2daw d2w"),
    ("ab|cd\nefgh\ni\njkl", "yy<C-v>jp yy<C-v>jP ylv<C-v>jp ylv<C-v>jlP yl<C-v>jjjp yjv<C-v>jp yl<C-v>j3p vjy<C-v>p <C-v>jly<C-v>jp $<C-v>jB~ $jj<C-v>kx vjp2k Vkhy Vhy Vky vjoy <C-v>jjy <C-v>khy VloU"),
    ("a b\n\n   x|\n\n\nyy z", "3J 4J k3J kddc2wZ<Esc>cBZ<Esc> chZ<Esc> >h y_ yG ygg dgeP ccZ<Esc>2ku # * v$> $vj~ kvjJ <C-v>kIZ<Esc> <C-v>kkcZ<Esc> 2jta2k j2w d2ge dG yyGp"),
    ("a|, b, c", "f, f,; dt, dt,. ct,x<Esc> t,x t,;x f,;, 2f, 2t, 3f,"),
]


def cases():
    out = []
    def add(text, keys):
        if (text, keys) not in out: out.append((text, keys))
    for t in WORDS:
        spots = sorted({0, len(t) // 3, len(t) // 2, max(len(t) - 1, 0)})
        for s in spots:
            if s < len(t) and t[s] == "\n" and s and t[s - 1] != "\n": s -= 1
            for k in MOTIONS:
                add(t[:s] + "|" + t[s:], k)
                if s: add(t[:s] + "|" + t[s:], "d" + k)
    for s in (SQL.index("id,"), SQL.index("name") + 2, SQL.index("1 and")):
        for k in OPERATORS: add(SQL[:s] + "|" + SQL[s:], k)
    for s in (SQL.index("id,"), SQL.index("users") + 1):
        for k in FINDS: add(SQL[:s] + "|" + SQL[s:], k)
    for t, ks in OTHERS:
        for k in re.split(r" +(?!\d*d<CR>)", ks.strip()): add(t, k)
    return out


DRIVER = r'''
let s:cases = json_decode(join(readfile(s:in), ""))
let s:out = []
for [s:lines, s:row, s:col, s:keys] in s:cases
  enew!
  for r in split('abcdefghijklmnopqrstuvwxyz0123456789"-', '\zs') | call setreg(r, []) | endfor
  let @/ = ''
  call setreg('"', 'zz')
  set ul=-1
  call setline(1, s:lines)
  set ul=1000
  delmarks!
  exe "normal! i\<Esc>"
  call cursor(s:row, s:col)
  delmarks!
  let s:k = substitute(s:keys, '<\([A-Za-z-]\+\)>', '\=eval("\"\\<" . submatch(1) . ">\"")', 'g')
  try
    silent! call feedkeys(s:k, 'xt')
  catch
  endtry
  let s:m = mode()
  let s:p = [line('.'), col('.')]
  if s:m =~# "[vV\<C-v>]" | exe "normal! \<Esc>" | endif
  call add(s:out, [getline(1, '$'), s:p[0], s:p[1], s:m])
endfor
call writefile([json_encode(s:out)], s:to)
qa!
'''


def ask(all):
    data = []
    for text, keys in all:
        at = text.index("|")
        before = text[:at].split("\n")
        data.append([(text[:at] + text[at + 1:]).split("\n"), len(before), len(before[-1].encode()) + 1, keys])
    with tempfile.TemporaryDirectory() as d:
        i, o, s = d + "/in.json", d + "/out.json", d + "/run.vim"
        json.dump(data, open(i, "w"))
        open(s, "w").write(f"set enc=utf-8\nscriptencoding utf-8\n{SET}\nlet s:in = '{i}'\nlet s:to = '{o}'\n" + DRIVER)
        subprocess.run([VIM, "-N", "-u", "NONE", "-i", "NONE", "-n", "-T", "dumb", "-S", s], timeout=600, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env={**os.environ, "LC_ALL": "en_US.UTF-8", "TERM": "xterm"})
        return json.load(open(o))


def quote(t): return '"' + t.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("$", "$$") + '"'


def main():
    all = cases()
    rows, last = [], None
    for (text, keys), (lines, row, col, mode) in zip(all, ask(all)):
        joined = "\n".join(lines).encode()
        at = min(sum(len(l.encode()) + 1 for l in lines[:row - 1]) + col - 1, len(joined))
        shown = (joined[:at] + b"|" + joined[at:]).decode()
        rows.append(f"    ({quote("" if text == last else text)}, {quote(keys)}, {quote(shown)}, {quote({'n': 'n', 'v': 'v', 'V': 'V'}.get(mode, 'b' if mode == chr(22) else mode))}),")
        last = text
    with open(OUT, "w") as f:
        f.write("/// What the real Vim does, as written by `packages/codeedit/vim_cases.py`: a text with the caret, which is the one\n/// before if it is empty, keys, and the text, the caret and the mode after them.\nnamespace codeedit\n\n")
        f.write(f"const VIM_CASES: [(str, str, str, str); {len(rows)}] = [\n" + "\n".join(rows) + "\n]\n")
    print(len(rows), "cases")


if __name__ == "__main__": main()
