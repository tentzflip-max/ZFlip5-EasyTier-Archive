const {chromium}=require('playwright-core'),fs=require('fs'),assert=require('assert')
;(async()=>{
fs.mkdirSync('build',{recursive:true})
const browser=await chromium.launch({executablePath:process.env.CHROME})
try{
const page=await browser.newPage({viewport:{width:390,height:844},locale:'zh-CN',colorScheme:'light'})
const errors=[]
page.on('pageerror',e=>errors.push(e.message))
await page.route('**/*',r=>{
 const path=new URL(r.request().url()).pathname
 if(path.includes('..')||!fs.existsSync('webroot'+path))return r.abort()
 return r.fulfill({path:'webroot'+path})
})
await page.addInitScript(config=>{
 window.ksu={moduleInfo:()=>JSON.stringify({moduleDir:'/data/adb/modules/easytier_magisk'}),exec:(cmd,opts,cb)=>{
 const arg=cmd.split(' ').slice(1).join(' ')
 const data={'config-mode':'toml','read-config':config,status:'running',dashboard:'running\non\non\non\nready\n192.0.2.5\nap0\nncm0',version:'2.7.2',peers:'[{"cost":"Local"},{"cost":"p2p"}]',latest:'{"tag_name":"v2.7.2"}',logs:'ok'}
 window[cb](0,data[arg]||'ok','')
 }}
},fs.readFileSync('config/config.toml','utf8'))
await page.goto('https://module.test/index.html')
await page.waitForSelector('#app .toml-config',{state:'attached',timeout:5000})
await page.waitForTimeout(500)
for(const [idx,name] of ['home','config','settings'].entries()){
 await page.locator('#shell>nav button').nth(idx).click()
 await page.waitForTimeout(280)
 assert(await page.evaluate(()=>document.body.scrollWidth<=innerWidth))
 await page.screenshot({path:'build/et-'+name+'.png'})
 console.log(name,await page.evaluate(()=>[document.body.scrollWidth,document.body.innerText.slice(0,210)]))
}
await page.click('#update')
await page.getByText('已是最新稳定版').waitFor({timeout:2000})
await page.selectOption('#theme','dark')
await page.locator('#shell>nav button').first().click()
await page.waitForTimeout(300)
await page.screenshot({path:'build/et-dark.png'})
await page.click('#logs')
await page.click('#close')
assert.deepEqual(errors,[])
assert((await page.locator('.toml-config').inputValue()).includes('network_name'))
}finally{await browser.close()}
})()
