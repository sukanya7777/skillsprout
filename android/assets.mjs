import {readFileSync,writeFileSync} from 'node:fs'
const read=name=>readFileSync(name,'utf8')
const app=read('app.js').split('\n').slice(1).join('\n')
 .replace(/live=location.protocol.*$/m,'live=false')
 .replace("fetch('/'+path","fetch(backend+'/'+path")
 .replace("window.open('https://wa.me/'","location.href=('https://wa.me/'")
 .replace(",'_blank','noopener')",")")
 .replace('Practice mode','Practice · Settings')
 .replace('Add a Sarvam key on the server for voice and AI tools.','Tap Settings above to connect to the live service.')
const html=read('index.html')
 .replace('<small id="mode">Family edition</small>','<button id="mode" style="width:auto">Settings</button>')
 .replace('<footer>',`<dialog id="setup"><h2>Live service</h2><p>Use only a server you trust. It receives your recordings and notes for Sarvam processing. Never enter a key here.</p>
 <label>Hey Granny server URL<input type="url" id="endpoint" placeholder="https://…"></label>
 <p id="feedback" role="status"></p><button class="green" id="connect">Connect</button>
 <button id="offline">Forget server &amp; practise</button><form method="dialog"><button>Close</button></form></dialog><footer>`)
 .replace('this browser','this app')
 .replace('<link rel="stylesheet" href="style.css">',()=>'<style>'+read('style.css')+'</style>')
 .replace('<script type="module" src="app.js"></script>',()=>'<script type="module">'+read('family.js')+'\n'+app+'\n'+read('android/connect.js')+'</script>')
writeFileSync(process.argv[2]+'/index.html',html)
