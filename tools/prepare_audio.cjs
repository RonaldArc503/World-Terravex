// node tools/prepare_audio.cjs <directory with the original MP3s>
// Source IDs follow the listening catalogue. Resolve by digest, never by folder order.
const fs = require("node:fs")
const path = require("node:path")
const {createHash} = require("node:crypto")
const {execFileSync} = require("node:child_process")
const root = path.resolve(__dirname, "..")
const library = path.join(root, "audio")
const report = path.join(root, "docs/pruebas/sonido")
const src = process.argv[2]
if (!src) throw Error("Indica la carpeta de MP3")
const files = new Map()
for (const name of fs.readdirSync(src).filter(n => /\.mp3$/i.test(n))) {
  const p = path.join(src, name)
  files.set(createHash("sha256").update(fs.readFileSync(p)).digest("hex"), p)
}
const sources = {
  "1": "b4eaaa3aea4438acf6f03935c339ab1a808032f1f10517d459ab8512497f63ee",
  "2": "b17ed6bae55236fd5232cb4da1da8e60be90042e9b4a6664472c2da09b1c6ed7",
  "3": "4069339f30cce9fd80b0d8764dac4c0ae6c0af2c1be44083b88b281b39959a68",
  "4": "da78583e5ab79eb63755e16f4800b249af56f3b9eef66f164c5827aa0e1078da",
  "5": "9d60e36086d30d03e95087f6d1a41e731381fc1888eb97dc7cd9b98d35f50fb5",
  "6": "55483c957e131166e3912d400264fd06c6dfb186a10b4cc8d132f721c72ba2c9",
  "8": "8949a8be81bf3a28b006078ab8e24ade2592bc40d7d01de5ac5475f4149a1b38",
  "9": "1186a27f0d9e04f6bd174ec5b52af8a61f695069402d1cd531f5edcca55fadb3",
  "11": "4d0cccf27475f52f83b48e2f8744f6a37fbaf7d970882a21b30314122ebc6f9f",
  "12": "07949e27b2240ca4974b00776eb895da6c4559fb0429f2a62e43d279852d148d",
  "13": "67b1d82a1f04b99ef5efb847afd948cc6c443c2947a527862852257487aa8eb7",
  "14": "42cfec0cc03951f1b1942dfb2e908e07653d95ebaddd90a139f56cff76fd76d6",
  "15": "842d9ffac3e2c296e99a2b76064912d704cf20f2b5b05468141987f994b20896",
  "16": "e37b86c7699d9ac3ed2430c099de7950cc57afee2d61f8222084f15ebacdd8d5",
  "17": "d95efba66f550c5cca3c9f184d1bdadb162861eb4b871cbd45de7b1e6f1f4a62",
  "18": "6045d1677221c52452ccd203984f401e307bf8dcec6a9a0499bee02032f48b4b",
  "19": "a58ed4a80c94350dfda92db95804240106b126e6c90791477e724a9c305fb724",
  "20": "f79daffb0ab53541a07691da0c6c2ea51473aeb91311f0665c5a19759bfa3ea0",
  "21": "16cff1ab7203cc09736bac319201b64019111502d28dbd5fc012b107a4f12e18",
  "22": "edc0590cf9e4c73d4f64415609caf11336f3056d97fa452c2a67e939d3994911",
  "23": "38c0a4ef91c1cecd9ca7cd1c17d0de7d0aef308aa72fbe963f1e7672663714f5",
  "24": "a1901813749e2bb7f98ac58c0f31ba46943e93ca597540673dbc30d3d4c3e8e0",
  "25": "f7c58e334f54dc1c3433e515bb9d398c825d16bc633d048b64d90bdd052893ea",
  "26": "d3e19293dace789ccbe77050a6edcfa5b2ab04b6a2b91d518b31d8764ad3fe69",
  "27": "3186fef0afa76a93601ff997b519ec7b85ff79c0be8faf586de4bb3e4bbf86b9",
  "28": "c932daea5e124925368c308d0fa2efb94ebe6c1c4eed536b5e8ad3c99529876b",
  "29": "f6370d705af6e1fbb249a1310b4e0681dafa4bc6ed3aa0555f7ff1a71e3fde95",
  "30": "f8a376e97b710d80f280c59e26fee2bc4d3620cd15d045d98be6ce4426f9462d",
  "31": "8be92167a17320e2768eeee3bdd487c817135177f78af65e5bbb53eba10d7cc4",
  "32": "53505fff8235c5e4eb55a29cadcd54c1ac9897787d038d7f4f9256a5b21d2eea",
  "33": "5e9b48957d05de3950b4571a13d6dbddc240a9f2c7ed3734b09007316ed08cf7",
  "34": "a0329252e75ec6126ff61ece0fab18805a750ef145f86be2cd95a4c80dbdc1f7",
  "35": "e341fb21e2cabad681a6ab986554e67d0e23b179ac7aa04a86afed146dd133f0",
  "36": "51596da8f80b86f3b42941f466f7b9a304b5f8f555e19cf8ce8189cfa6b27b98",
  "37": "28c8bcf1d1de1f93c09a638736876b132a05ef3b5f481726aea0f252a8bb73fe",
  "38": "ffdd9b5ae14039d5254b21f1e2762d858383b451f9d07b42597664eb5c3edb96"
}
const jobs = []
const loop = (n, name, cross) => jobs.push({n, name, cross, stereo:true})
const shots = (n, name, pairs) => pairs.forEach(([start,end],i) => jobs.push({n,name:name+(pairs.length>1?i+1:""), start, end}))
loop(1, "amanecer", 2)
loop(4, "corriente", .8)
loop(5, "noche", 2)
loop(6, "ribera", 1.5)
loop(14, "incendio", 1)
loop(15, "fogata", 1.5)
loop(25, "cascada", 1)
loop(26, "viento", 2.5)
jobs.push({n:18, name:"guerra", stereo:true})
shots(2, "ulula", [[0,3.4],[11.45,15.6],[26.4,30]])
shots(3, "claro", [[0,2]])
shots(8, "grillo", [[.18,1.36],[1.4,2.97]])
shots(9, "vuelo", [[0,1]])
shots(11, "rana", [[.18,1.65],[1.82,3.99]])
shots(12, "tabla", [[0,.38],[.39,1.4]])
shots(13, "hojas", [[.4,.81],[.84,1.32],[2.8,3.12],[3.14,3.62]])
shots(16, "yunque", [[0,1.65]])
shots(17, "piedra", [[.71,1.06],[1.42,1.95],[3.82,4.13]])
shots(24, "astilla", [[.42,1.17],[1.26,1.68]])
shots(27, "alas", [[.18,1.34],[5.15,6.42]])
shots(28, "hacha", [.66,1.66,2.66,3.62,4.56,5.58,6.7,7.66].map(t=>[t-.08,t+.56]))
shots(29, "sierra", [[.03,1.34]])
shots(29, "remate", [[1.345,1.99]])
// Keep the cracking branches and final impact. Align both hoe attacks at ~35 ms.
shots(30, "caida", [[0,3]])
shots(31, "azada1", [[.068,1.37]])
shots(32, "azada2", [[.048,1.36]])
shots(33, "siega", [[.04,.86]])
// Keep the loud thunder out of the repeating rain. Each strike has its own delay.
loop(19, "lluvia", 1.5)
jobs.push({n:20,name:"aguacero",cross:1.5,end:19.5,stereo:true})
shots(21, "retumbo", [[4.92,14.59]])
shots(22, "trueno1", [[0,3.08]])
shots(23, "trueno2", [[0,3.0]])
// Sword fight v1. Keep the isolated steel hit out of the crowd loop.
jobs.push({n:34,name:"espadas",cross:.42,end:18.4,stereo:true})
shots(34, "filo", [[18.46,19.68]])
// Fixed gains target -23 LUFS without compressing the musical dynamics.
jobs.push({n:35,name:"ambiente01",stereo:true,db:-7.2},
          {n:36,name:"ambiente02",stereo:true,db:-6.2},
          {n:37,name:"ambiente03",stereo:true,db:-2.5})
shots(38,"conejo",[[0,.72]])
const selected = process.argv.includes("--musica") ? [35,36,37,38] :
  process.argv.includes("--espadas") ? [34] :
  process.argv.includes("--clima") ? [19,20,21,22,23] : null
const manifest = ["origen,archivo,segundos,bucle,fundido_s,LUFS,dBTP"]
const opts = {maxBuffer:32*1024*1024,windowsHide:true}
const ff = (args,input) => execFileSync("ffmpeg",["-hide_banner","-loglevel","error","-y",...args],{...opts,input})
fs.mkdirSync(report,{recursive:true})
fs.mkdirSync(library,{recursive:true})
if (selected) {
  const existing=fs.readFileSync(path.join(report,"niveles.csv"),"utf8").trim().split(/\r?\n/).slice(1)
  manifest.push(...existing.filter(row=>!selected.includes(Number(row.split(",")[0]))))
}
const decoded = new Map()
for (const {n,name,cross=0,stereo,start=0,end,db} of jobs) {
  if (selected && !selected.includes(n)) continue
  const ch = stereo?2:1, rate = stereo?44100:32000
  const source = files.get(sources[n])
  if (!source) throw Error("Falta la toma "+n)
  const asset=name+(stereo?".ogg":".wav")
  const dest=path.join(library,asset)
  if (db!==undefined) {
    // Long songs exceed the pipe buffer as decoded stereo PCM.
    const seconds=Number(execFileSync("ffprobe",["-v","error","-show_entries","format=duration","-of","csv=p=0",source],opts))
    ff(["-i",source,"-vn","-map_metadata","-1","-af","volume="+db+"dB,afade=t=out:st="+(seconds-4)+":d=4",
        "-ar",rate,"-ac",ch,"-c:a","libvorbis","-q:a","5",dest])
    measure(n,asset,seconds,cross)
    continue
  }
  if (!decoded.has(n)) {
    const pcm=ff(["-i",source,"-af","highpass=f="+(stereo?42:60),"-ar",rate,"-ac",ch,"-f","f32le","-"])
    decoded.set(n,new Float32Array(pcm.buffer,pcm.byteOffset,pcm.length/4))
  }
  const raw = decoded.get(n).subarray(Math.round(start*rate)*ch,end?Math.round(end*rate)*ch:undefined)
  const fade = Math.round(rate*cross)
  const count = raw.length/ch-fade
  const pcm = new Float32Array(count*ch)
  let peak=0, energy=0
  // Begin after the overlap. Blend the tail with the original head so the
  // last sample flows into the first even with the engine's ordinary loop.
  for (let t=0;t<count;t++) {
    const u = (t-count+fade)/Math.max(1,fade)
    for (let k=0;k<ch;k++) {
      let s=raw[(t+fade)*ch+k]
      if (fade && u>=0) s=s*Math.cos(u*Math.PI/2)+raw[(t-count+fade)*ch+k]*Math.sin(u*Math.PI/2)
      if (!fade) s*=Math.min(1,(t+1)/(.001*rate),(count-t)/((stereo || name==="retumbo" ? .22 : .035)*rate))
      pcm[t*ch+k]=s
      peak=Math.max(peak,Math.abs(s))
      energy+=s*s
    }
  }
  const rms=Math.sqrt(energy/pcm.length)
  if (!rms || !peak) throw Error("Corte vacío "+name)
  // Gentle soft knee only on transient peaks. Reserve extra space for the codec.
  // A very short spike dominates each hoe strike. Bring the scrape up
  // under the same soft ceiling without raising the playback bus.
  const limit=name.startsWith("azada") ? 3.8 : 1.85
  const scale=Math.min((stereo ? .061 : .091)/rms,limit/peak)
  for(let i=0;i<pcm.length;i++) pcm[i]=.56*Math.tanh(pcm[i]*scale/.56)
  ff(["-f","f32le","-ar",rate,"-ac",ch,"-i","-","-map_metadata","-1",...(stereo?["-c:a","libvorbis","-q:a","5"]:["-c:a","pcm_s16le"]),dest], Buffer.from(pcm.buffer))
  measure(n,asset,count/rate,cross)
  decoded.delete(n-1)
}
function measure(n,asset,seconds,cross) {
  const dest=path.join(library,asset)
  // Pad short hits to a complete loudness window for the measurement only.
  const result=require("node:child_process").spawnSync("ffmpeg",["-nostats","-i",dest,"-af","apad=pad_dur=0.42,loudnorm=print_format=json","-f","null","-"],{...opts,encoding:"utf8"})
  const m=JSON.parse(result.stderr.match(/\{\s*"input_i"[^}]*\}/)[0])
  if (!Number.isFinite(+m.input_i) || +m.input_tp > -2) throw Error(asset+" "+m.input_i+" "+m.input_tp)
  const row=[n,asset,seconds.toFixed(3),+!!cross,cross,m.input_i,m.input_tp].join(",")
  console.log(row)
  manifest.push(row)
}
fs.writeFileSync(path.join(report,"niveles.csv"),manifest.join("\n")+"\n")
