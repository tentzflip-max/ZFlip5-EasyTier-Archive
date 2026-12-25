'use strict'
const byId = id => document.getElementById(id)
const icons = {
  refresh:'M20 4v6h-6 M20 10a8 8 0 1 0 0 5',
  restart:'M4 4v6h6 M4 10a8 8 0 1 1 0 5',
  home:'M3 10 12 3l9 7v10H15v-6H9v6H3Z',
  config:'M4 7h4m4 0h8M4 17h8m4 0h4M8 5h4v4H8zM12 15h4v4h-4z',
  settings:'M12 2 21 7v10l-9 5-9-5V7Z M16 12a4 4 0 1 0-8 0 4 4 0 1 0 8 0',
  share:'M3 8h17l-4-4m5 12H4l4 4',
  wifi:'M2 8q10-9 20 0M5 12q7-7 14 0M8 16q4-4 8 0M12 20h.01',
  usb:'M12 22V3l-2 2m2-2 2 2M12 17l-6-5V9m6 5 6-5V7',
  power:'M12 2v9M7 5a9 9 0 1 0 10 0',
  log:'M5 3h14v18H5zM9 8h6m-6 4h6m-6 4h3',
  box:'M3 7l9-5 9 5v10l-9 5-9-5ZM3 7l9 5 9-5m-9 5v10',
  chip:'M5 5h14v14H5zM9 2v3m6-3v3M9 19v3m6-3v3M2 9h3m-3 6h3M19 9h3m-3 6h3',
  theme:'M20 15A9 9 0 0 1 9 3a9 9 0 1 0 11 12Z',
  link:'M14 3h7v7m0-7L10 14M9 5H4v15h15v-5'
}
for (const node of document.querySelectorAll('[data-icon]')) {
  node.insertAdjacentHTML('afterbegin','<svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.8" fill="none"><path d="'+icons[node.dataset.icon]+'"/></svg>')
}
const media = matchMedia('(prefers-color-scheme: dark)')
function applyTheme(){
  const mode = byId('theme').value
  document.documentElement.classList.toggle('dark',mode==='dark'||(mode==='auto'&&media.matches))
}
byId('theme').value = localStorage.getItem('et-theme') || 'auto'
byId('theme').onchange = e => { localStorage.setItem('et-theme',e.target.value); applyTheme() }
media.onchange = applyTheme
applyTheme()
let serial = 0, busy = false, updating = false, timer, version
function command(args){
  return new Promise((resolve,reject)=>{
    if(!window.ksu) return reject(Error('请从模块管理器打开'))
    const key='et_callback_'+(++serial)
    const timeout=setTimeout(()=>{delete window[key];reject(Error('操作超时'))},20000)
    window[key]=(code,out,err)=>{
      clearTimeout(timeout)
      delete window[key]
      if(code===0) resolve(out.trim())
      else reject(Error(err?.trim() || '操作失败'))
    }
    ksu.exec('/data/adb/modules/easytier_magisk/webui.sh '+args,'{}',key)
  })
}
function show(message){
  const toast=byId('toast')
  toast.textContent=message.slice(0,160)
  toast.hidden=false
  clearTimeout(timer)
  timer=setTimeout(()=>toast.hidden=true,3200)
}
const controls=['power','boot','forward','restart']
async function refresh(){
  if(updating || busy || document.hidden) return
  updating=true
  try {
    const [state,target,boot,forward,status,ip,...devices]=(await command('dashboard')).split('\n')
    if(busy) return
    const live=state==='running'
    byId('state').textContent=live?'运行中':target==='on'?'等待启动':'已停止'
    byId('hero').classList.toggle('on',live)
    byId('address').textContent=ip==='-'?'—':ip
    byId('power').checked=live || target==='on'
    byId('boot').checked=boot==='on'
    byId('forward').checked=forward==='on'
    for(const id of controls) byId(id).disabled=id==='restart'&&!live
    for(const [id,pattern] of [['wifi',/^(ap|swlan|softap|wlan|p2p-wlan)/],['usb',/^(usb|rndis|ncm)/]]){
      byId(id).textContent=devices.includes('unknown')?'未知':devices.some(d=>pattern.test(d))?'已开启':'未开启'
    }
    byId('detail').textContent=forward!=='on'?'开启后允许共享设备与组网双方主动访问':!live?'等待组网启动':({ready:'转发规则已就绪，请确保已发布共享子网',error:'规则检查失败，请查看日志'})[status]||'等待共享接口或虚拟网卡'
    let peers=live?'对等连接未知':'组网服务已关闭'
    if(live) try{
      const rows=JSON.parse(await command('peers'))
      if(Array.isArray(rows)){
        const local=rows.find(p=>String(p.cost).toLowerCase()==='local')
        if(ip==='-' && local?.ipv4) byId('address').textContent=local.ipv4
        const count=rows.filter(p=>String(p.cost).toLowerCase()!=='local' && p.cost!==0).length
        peers=count?'已连接 '+count+' 个对等节点':'等待对等节点'
      }
    }catch{}
    byId('peer').textContent=peers
    if(!version){
      version=(await command('version')).match(/\d+\.\d+\.\d+/)?.[0]
      byId('version').textContent=version?'v'+version:'未知'
      byId('core').textContent='EasyTier Core  '+byId('version').textContent
    }
  }catch(e){
    byId('state').textContent='状态未知'
    byId('peer').textContent=e.message
    controls.forEach(id=>byId(id).disabled=true)
  }finally{updating=false}
}
async function act(args){
  if(busy) return
  busy=true
  controls.forEach(id=>byId(id).disabled=true)
  try{show(await command(args))}catch(e){show(e.message)}
  finally{busy=false;await refresh();setTimeout(refresh,1500)}
}
byId('power').onchange=e=>act(e.target.checked?'start':'stop')
for(const [id,arg] of [['boot','autostart'],['forward','forwarding']]){
  byId(id).onchange=e=>act(arg+(e.target.checked?' on':' off'))
}
byId('restart').onclick=()=>act('restart')
byId('refresh').onclick=refresh
byId('logs').onclick=async()=>{
  try{byId('lines').textContent=await command('logs');document.querySelector('dialog').showModal()}
  catch(e){show(e.message)}
}
byId('close').onclick=()=>document.querySelector('dialog').close()
byId('update').onclick=async e=>{
  const button=e.currentTarget
  button.disabled=true
  byId('result').textContent='正在检查 GitHub 稳定版…'
  try{
    const tag=JSON.parse(await command('latest')).tag_name
    if(!/^v\d+\.\d+\.\d+$/.test(tag)) throw Error()
    byId('result').textContent=tag==='v'+version?'已是最新稳定版':'官方最新稳定版为 '+tag+'，可查看发布说明'
  }catch{byId('result').textContent='检查失败，请稍后重试或访问官方发布页'}
  finally{button.disabled=false}
}
const tabs=[...document.querySelectorAll('#shell>nav button')]
tabs.forEach((button,i)=>button.onclick=()=>{
  tabs.forEach((b,j)=>{
    if(i===j)b.setAttribute('aria-current','page')
    else b.removeAttribute('aria-current')
    byId(['home','config','settings'][j]).hidden=i!==j
  })
  byId('title').textContent=['EasyTier 自用版','网络配置','设置'][i]
  byId('refresh').hidden=i!==0
  requestAnimationFrame(()=>window.scrollTo(0,0))
  if(i===0)refresh()
})
document.addEventListener('visibilitychange',refresh)
setInterval(()=>{if(!byId('home').hidden)refresh()},8000)
refresh()
