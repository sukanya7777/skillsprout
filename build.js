import {readFileSync,writeFileSync} from 'node:fs'
const read=file=>readFileSync(file,'utf8')
writeFileSync('practice.html',read('index.html')
 .replace('<link rel="stylesheet" href="style.css">',()=>'<style>'+read('style.css')+'</style>')
 .replace('<script type="module" src="app.js"></script>',()=>'<script type="module">'+read('family.js')+'\n'+read('app.js').split('\n').slice(1).join('\n')+'</script>'))
