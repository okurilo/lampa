import assert from 'node:assert/strict'
import fs from 'node:fs'
import vm from 'node:vm'
const read = file => fs.readFileSync('frontend/'+file,'utf8')
const js = read('build/github/lampa/app.min.js')
assert.doesNotMatch(js,/vast_banner|vast_url|ima3\.js|imasdk\.googleapis|ad_preroll_start|extend_premium_|personal\.lampa|metric_adview/)
assert.equal((read('src/interaction/player.js').match(/Preroll\.show\(/g)||[]).length,6)
const input = read('src/interaction/advert/preroll.js')
const ctx = {window:{}, developer:{ads:true}}
vm.runInNewContext(input.replace('export default','this.preroll ='),ctx)
let hits=0
for(const data of [{url:'demo.mp4'},{vast_url:'https://invalid.invalid'},{vast_banner:'x'},
    {vast_url:'x',vast_banner:'x'},{},{series:1},{series:2}]){
    let before=hits
    ctx.preroll.show(data,()=>hits++)
    assert.equal(hits,before+1)
}
ctx.preroll.show({},()=>ctx.preroll.show({},()=>hits++))
assert.equal(hits,8)
const seg = read('src/interaction/player/segments.js').replace(/^import .*$/gm,'').replace('export default','this.api =')
const scope={Subscribe:()=>({send(){}}),Arrays:{isArray:Array.isArray,isObject:o=>typeof o==='object'}}
vm.runInNewContext(seg,scope)
scope.api.set({ad:[{start:50,end:70}],skip:[{start:0,end:10}]})
assert.equal(scope.api.get(55).type,'ad')
assert.equal(scope.api.get(3).type,'skip')
assert.equal(scope.api.get(22),false)
console.log('Continuation, no SDK, segment checks OK')
