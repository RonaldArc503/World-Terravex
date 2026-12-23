extends RefCounted

# Eleven-pixel originals, baked once. The toolbar uses nearest-neighbour scaling.
const PALETTE:={
	"w":"fff7da","y":"ffdb71","o":"e9963f","b":"a65b39","r":"ec5940",
	"p":"a53442","g":"a7e06c","l":"55b46b","d":"267769","c":"88edee",
	"a":"3db5da","s":"2675ab","v":"365084","m":"c6dce0","t":"7296aa",
	"i":"263345","k":"111e27"
}
const ART:={
	"water":[
		".....w.....","....cwc....","...cwcca...","..cwcaaaa..",".accaaaaas.",
		".acaaaaaas.",".aaawcccas.",".sccaassss.",".ssassvvs..","..vvvvvvv..","....vvv...."],
	"deep":[
		"....c......","...cwc...a.","..cwcca....",".accaas....","acaaasss...",
		"asssssvs.a.","sssvvvs..c.",".svvvv..ccc","..vvv...aaa",".....a...s.",".........v."],
	"shallow":[
		"...........",".....c.....","...acwwc...","..ccacccaa.",".wwccaaaaas",
		"caaaawccaaa","sawwwyyywss",".soyooyyob.","...booybb..","....bbb....","..........."],
	"grass":[
		"...........",".....g.....","...ggygg...","..glgggll..","ggggllgllld",
		"loolggllddb","obbollddbbb",".boyobbbbp.","...obobp...","....bbp....","..........."],
	"hill":[
		"...........","...ggy.....","..gwyll....",".ggyggdlgg.",".glglllgllg",
		"lygllggllld","oggglllddvb",".oboldddbb.","...obbbb...","....bbp....","..........."],
	"mountain":[
		".....w.....","....wwm....","...wwmmm...","...wtmvt...", "..mtvtivt..",
		".mtmtvvtvm.","wmtvttvvivt","gttvvviivvd",".ldtvvivdd.","...ddvvv...",".....v....."],
	"lift":[
		".......ggg.","..g....ggyg",".ggg...gooy","ggggg...ob.","..g....ob..",
		"..l...ob...","...mmob....","..wwmt.....",".wwmtt.....",".wmtt......",".ttt......."],
	"dig":[
		".yyy.......","y..yo......",".yyo.......","..ob.....r.","...ob....r.",
		"....ob..rrr",".....o..prp","....mmtt.p.","....wmwmt..",".....wmmt..","......ttt.."],
	"smooth":[
		"....ww.....","...ywwyo...","..oyyyoo...","...booob...","..wwwwwwww.",
		".mmmmmmmmt.","..tttttttt.","...........","..ggggglgg.","glllldlllll","obbbbbbbbbb"],
	"restore":[
		"......gggg.",".....gwwgl.","ggg..gygll.","lygglglld..",".llglll....",
		"...dll..y..","..g.l..ywy.",".glglg..y..","glllldggllg",".oboddobbd.","...bbbb...."],
	"undo":[
		"...........","....w......","...ww......","..wwwyyy...",".wwyywyyyo.",
		"yyyyy...yo.",".oyyy....yo","..oyy....oo","...oy...oo.","....o..ob..","..........."],
	"redo":[
		"...........","......w....","......ww...","...yyywww..",".oyyywyyww.",
		".oy...yyyyy","oy....yyyo.","oo....yyo..",".oo...yo...","..bo..o....","..........."],
	"ocean":[
		"....www....","..wwccwcc..",".wcacccaaa.",".cwccaaaasa","ccaaaaassss",
		"caaaaassssc","aacwwccsssa","sccaaaawcca",".ssssssass.","..svvsvvv..","....vvv...."],
	"world":[
		"...ccccc...","..cwwwgac..",".ccgggglaa.","cagggglaaaa","caglllaasgg",
		"caalggasggl","aaaaglassld",".asaldaasv.",".sasddsssv.","..sssssvv..","...vvvvv..."],
	"paw":[
		"...yy.yy...","..yww.yww..","..yyo.yyo..","yo.oo.oo.oy","wy..yyy..yw",
		"yo.ywwwy.oy",".oywwwwyyo.","..ywwwwyy..",".ywwwwwwyy.",".oyyyoyyyo.","..ooo.ooo.."],
	"arms":[
		"ww.......ww","wmw.....wmw",".wmw...wmw.",".twmt.wmwt.","..twmmwwt..",
		"...twmmw...",".y.wmttwt.y",".oowt.twoo.","..oo...oo..",".b.y...y.b.","y.........y"],
	"crown":[
		".....w.....","....yyy....","w....o....w","yy..ywy..yy","ywy.ywy.ywy",
		".ywywwwywy.",".oyyyyyyyo.",".obborobbo.",".ywyryyywy.",".ooooooooo.","..bbbbbbb.."],
	"map":[
		"...ww....ww",".wwymw..wwy","wwgytywwyyy","yglytyymggb","ygyytagmglo",
		"yyyaaaamyyo","yaaatyyaayo","aygytyymyaa","ygywtggmyyo","yww..ywmyww","w......ww.."],
	"gear":[
		"....www....",".mw.mmm.wm.",".mwwwwwwwm.","..wmtttmw..","wmwt...tmwm",
		"wmwt...tmwm","tmwt...tmmt","..mmtttmm..",".wmmmmmmmt.",".tt.mmm.tt.","....ttt...."],
	"pause":[
		"...........",".www...www.",".wyy...wyy.",".wyy...wyy.",".wyy...wyy.",
		".wyy...wyy.",".wyy...wyy.",".yyy...yyy.",".yyy...yyy.",".ooo...ooo.","..........."],
	"play":[
		"..w........","..www......","..wgyy.....","..wggggg...","..wgggggg..",
		"..wggggggg.","..wgggggl..","..wgggll...","..ggll.....","..ll.......","..l........"],
	"hole":[
		"....cca....","..acwwwca..",".acvkkkvca.",".cvkkkkkvc.","vcikkkkkaaw",
		"acikivaaaww","wccwwwwwci.","wcaaiikkva.","..avkkiva..","...accca...",".....v....."],
	"tsar":[
		"...r...r...","...rrrrr...","....mmm....","...twwmt...","..twwmmmt..",
		"..prrrrrp..","..mwwwmmt..","..mwwmmmt..","..prrrrrp..","...tmmmt...","....ttt...."],
	"nuke":[
		"....yyy....","..yy...yy..",".yo.....oy.","yyyo...oyyy","yyyy...yyyy",
		"....ywy....","....oyo....",".y..yyy..y.",".y.oyyyo.y.","..yyyyyyy..","....ooo...."],
	"snap":[
		"...y.y.....","...w.y.y...","...y.y.y.y.","...yoyoyoy.",".y.yyyyyyy.",
		".wyyyaayyo.","..yyaccayo.","..oyyaayyo.","...oyyyyo..","...acccca..","...yyyyyy.."],
	"bolt":[
		"......www..",".....wwy...","....wwy....","...wwy.....","..wwwwwww..",
		".yyyyyyy...",".....yy....","....yy.....","...yy......","..yo.......",".o........."],
	"flame":[
		".....r.....","....ro.....","....ror....","...royor.r.",".r.rooyr.or",
		".orrooyoor.",".rooyyyyo..","rooyywyyoor","rooywwwyoor",".royyyyyo..","..rrooor..."],
	"dove":[
		".w.........",".ww..w.....",".www.ww....","..wwwwm.ww.","..mwwwwwwkw",
		"...mwwwwwwy","w..wwwwmm.g","wwwwwwmm.gl",".mwmmm..l..","..m....lg..","......l...."],
	"drop":[
		".....w.....",".....c.....","....ccc....","...cccca...","...cwcca...",
		"..cwcccaa..",".acwcccaas.",".acccaaaas.",".aaaaaaass.","..aaaaass..","...sssss..."],
	"person":[
		"...bbbb....","..booobb...","..boyyyb...","..bykyky...","...yoooy...",
		"..rryyrrr..",".yrraarrry.",".yraaaarry.","...sssss...","...ss.ss...","..bbb.bbb.."]
}
# Small symbols for command tiles. Each row is seven bits.
const MINI:={
	"round":[28,62,127,127,127,62,28],"square":[127,127,127,127,127,127,127],
	"wild":[12,126,63,126,127,30,44],"soft":[8,42,28,127,28,42,8],
	"stroke":[3,7,14,28,56,112,96],"fill":[8,20,42,81,58,28,8],"outline":[28,34,65,65,65,34,28],
	"tree":[8,28,62,28,62,127,8],"sprout":[0,3,55,30,8,8,62],"fruit":[10,12,54,127,95,62,20],
	"axe":[60,124,124,42,4,2,1],"sun":[73,28,62,127,62,28,73],"cycle":[29,35,71,0,113,98,92],
	"boat":[8,12,14,47,127,62,85],"cloud":[0,28,62,127,127,0,0],"rain":[28,62,127,127,0,42,84],
	"pin":[28,62,54,62,28,8,8],"home":[8,28,62,127,54,54,54],"flag":[126,127,126,120,64,64,64],
	"book":[0,54,127,73,127,73,54],"shield":[8,62,127,127,62,28,8],"heart":[0,54,127,127,62,28,8],
	"people":[34,119,34,8,62,127,107],"road":[28,34,65,30,32,65,62],"hammer":[28,62,28,8,8,8,8],
	"wheat":[8,42,28,42,28,8,8],"lamp":[28,62,119,62,28,0,28],"temple":[8,28,62,0,42,42,127],
	"tower":[85,127,62,54,62,54,119],"mill":[48,51,22,8,52,102,6],"border":[85,65,0,65,0,65,85],
	"tag":[120,92,126,127,62,28,8],"info":[8,0,24,8,8,8,28],"eye":[0,28,54,107,54,28,0],
	"save":[126,82,82,127,99,99,127],"folder":[96,126,64,127,127,126,124],"plus":[0,8,8,62,8,8,0],
	"screen":[127,65,65,65,127,8,28],"chart":[1,5,5,21,21,85,85],"expand":[99,65,0,0,0,65,99],
	"keys":[0,127,85,127,65,127,0],"cross":[0,34,20,8,20,34,0],"music":[15,9,9,9,57,59,3],
	"peace":[8,8,107,62,28,8,0],"skull":[62,127,73,127,54,62,42],"check":[0,1,2,68,40,16,0]
}
var textures:Dictionary={}

func icon(key:String) -> Texture2D:
	if textures.has(key): return textures[key]
	var art:=ART.has(key)
	var n:=11 if art else 7
	var image:=Image.create(n,n,false,Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			if art:
				var shade:String=ART[key][y][x]
				if shade!=".": image.set_pixel(x,y,Color(PALETTE[shade]))
			elif MINI[key][y]&(64>>x):
				image.set_pixel(x,y,Color.WHITE)
	textures[key]=ImageTexture.create_from_image(image)
	return textures[key]
