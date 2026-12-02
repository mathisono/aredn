// Current native-rendered fixtures. All browser traffic intercepted; no node writes.
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright-core');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const output=path.resolve(process.env.GPS_OUTPUT||'results/time-ui');
const cases=JSON.parse(fs.readFileSync(path.join(output,'render-cases.json')));
const captions=['clock source','last clock update','last synchronization','synchronization age','connection','receiver','receiver status','last observation','server','update mode','stratum','last observation'];
const rgb=s=>(s.match(/[\d.]+/g)||[]).slice(0,3).map(Number);
function contrast(a,b){
 const luminance=c=>rgb(c).map(x=>x/255).map(x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4).reduce((n,x,i)=>n+x*[.2126,.7152,.0722][i],0);
 const x=luminance(a),y=luminance(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05);
}
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM||'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const rows=[],popupRows=[],errors=[],contrastIssues=[],contrastMeasurements=[];
 const measure=(scope,theme,state,ratio)=>{const old=contrastMeasurements.find(x=>x.scope===scope&&x.theme===theme&&x.state===state);if(old)old.minimumRatio=Math.min(old.minimumRatio,ratio);else contrastMeasurements.push({scope,theme,state,minimumRatio:ratio});assert.ok(ratio>=4.5,`${scope} ${theme} ${state}: contrast ${ratio.toFixed(2)} < 4.5`);};
 try {
  for(const authenticated of [true,false]) for(const width of [320,375,768,960]) {
   const page=await browser.newPage({viewport:{width,height:1000}});
   page.on('pageerror',e=>errors.push(e.message));
   await page.route('**/*',route=>route.abort());
   for(const test of cases) for(const theme of ['light','dark','color-blind','high-contrast']) {
    await page.setContent(fs.readFileSync(path.join(output,test.name+'.html'),'utf8'));
    await page.evaluate(({authenticated,mobile})=>{document.body.classList.toggle('authenticated',authenticated);document.body.classList.toggle('mobile',mobile);},{authenticated,mobile:width<768});
    await page.addStyleTag({content:fs.readFileSync(path.join(output,'themes',theme+'.css'),'utf8')});
    const badge=page.locator('.time-sync-status');
    assert.equal(await badge.textContent(),test.label);
    assert.ok(await badge.evaluate((e,s)=>e.classList.contains(s),test.state));
    assert.equal(await badge.getAttribute('aria-label'),null);
    assert.equal(await badge.getAttribute('role'),null);
    const style=await badge.evaluate(e=>{const s=getComputedStyle(e),r=e.getBoundingClientRect();return {background:s.backgroundColor,color:s.color,size:s.fontSize,padding:s.padding,radius:s.borderRadius,display:s.display,left:r.left,right:r.right,margin:s.marginLeft};});
    assert.ok(style.left>=0&&style.right<=width,`badge overflow: ${test.name} ${width}`);
    const time=await page.locator('.time-value').boundingBox(),zone=await page.locator('.time-zone').boundingBox(),lock=await badge.boundingBox();
    assert.ok(time.x+time.width<=zone.x+.5&&zone.x+zone.width<=lock.x+.5,'clock, timezone and badge ordered on one line');
    assert.ok(Math.max(time.y,zone.y,lock.y)<Math.min(time.y+time.height,zone.y+zone.height,lock.y+lock.height),'clock, timezone and badge share one line');
    assert.equal(style.radius,'5px');assert.equal(style.padding,'2px 5px');assert.equal(style.margin,'4px');assert.equal(style.display,'inline-block');
    const expected=await page.evaluate(state=>{const e=document.createElement('i');e.style.backgroundColor=state==='pending'?'#f4c542':getComputedStyle(document.documentElement).getPropertyValue(state==='locked'?'--firmware-status-bg-color-positive':'--firmware-status-bg-color-negative');document.body.append(e);const color=getComputedStyle(e).backgroundColor;e.remove();return color;},test.state);
    assert.equal(style.background,expected);
    const ratio=contrast(style.color,style.background);
    measure('primary badge',theme,test.state,ratio);
    if(ratio<4.5&&!contrastIssues.some(i=>i.theme===theme&&i.state===test.state))contrastIssues.push({theme,state:test.state,ratio,foreground:style.color,background:style.background});
    const text=await page.locator('#health').innerText();
    assert.ok(!text.includes('Source:')&&!text.includes('/dev/tty'));
    const styles=await page.evaluate(()=>{const a=getComputedStyle(document.querySelector('#health .ctrl>.t')),b=getComputedStyle(document.querySelector('.time-zone'));return ['fontSize','fontFamily','fontWeight','color'].map(k=>[a[k],b[k]]);});
    for(const [a,b] of styles)assert.equal(a,b,'clock and timezone style unchanged');
    assert.equal(await page.locator('.time-zone').textContent(),'UTC');
    if(test.gpsLabel){assert.equal(await page.locator('.gps-lock-status').textContent(),test.gpsLabel);assert.ok(await page.locator('.gps-lock-status').evaluate((e,s)=>e.classList.contains(s),test.gpsState));const c=await page.locator('.gps-lock-status').evaluate(e=>({fg:getComputedStyle(e).color,bg:getComputedStyle(e).backgroundColor}));measure('secondary GPS badge',theme,test.gpsState,contrast(c.fg,c.bg));}
    else assert.equal(await page.locator('.gps-lock-status').count(),0);
    rows.push({name:test.name,width,theme,authenticated,passed:true});
    if(authenticated&&theme==='light'&&[375,960].includes(width)&&['gps-success','ntp-only','gps-disabled','pc-and-gps'].includes(test.name))await page.locator('article').screenshot({path:path.join(output,`fixture-status-${test.name}-${width}.png`)});
    if(!authenticated)continue;
    await page.evaluate(body=>{const d=document.querySelector('#ctrl-modal');d.innerHTML=body;d.showModal();},fs.readFileSync(path.join(output,test.name+'-popup.html'),'utf8'));
    const cells=page.locator('.time-status-details .i');
    assert.equal(await cells.count(),12);
    const actual=await cells.locator('div:last-child').allTextContents();assert.deepEqual(actual,captions);
    assert.ok(actual.every(x=>x===x.toLowerCase()));
    const groups=page.locator('.time-status-details .cols');assert.equal(await groups.count(),6);
    for(const group of await groups.all())assert.equal(await group.locator('.i').count(),2);
    assert.equal(await page.locator('.time-status-details img,.time-status-details svg,.time-status-details script').count(),0);
    for(const [selector,scope]of [['div:first-child','diagnostic value'],['div:last-child','diagnostic caption']]){const c=await cells.locator(selector).first().evaluate(e=>({fg:getComputedStyle(e).color,bg:getComputedStyle(document.querySelector('#ctrl-modal')).backgroundColor}));measure(scope,theme,'text',contrast(c.fg,c.bg));}
    for(const cell of await cells.all()) {
     const rects=await cell.locator('div:first-child').evaluate(e=>{const r=document.createRange();r.selectNodeContents(e);return [...r.getClientRects()].map(x=>({left:x.left,right:x.right}));});
     for(const r of rects)assert.ok(r.left>=-.5&&r.right<=width+.5,`diagnostic text clipped: ${test.name} ${width} ${JSON.stringify(r)}`);
    }
    const history=await cells.nth(2).locator('div').first().textContent();
    assert.equal(history==='Not recorded',!test.expectHistory,`verified history: ${test.name}`);
    if(test.sync==='pc'){assert.equal(await cells.nth(0).locator('div').first().textContent(),'Local PC');assert.equal(await cells.nth(3).locator('div').first().textContent(),'Not recorded');}
    assert.equal(await page.locator('[hx-get*="u-time-status"]').count(),0);
    assert.equal(await page.locator('#ctrl-modal [hx-trigger*="every"]').count(),0);
    popupRows.push({name:test.name,width,theme,fields:12,passed:true});
    if(theme==='light'&&[375,960].includes(width)&&['gps-success','ntp-only','gps-disabled','pc-and-gps'].includes(test.name))await page.locator('#ctrl-modal').screenshot({path:path.join(output,`fixture-popup-${test.name}-${width}.png`)});
    await page.evaluate(()=>{const d=document.querySelector('#ctrl-modal');d.close();d.innerHTML='';});
   }
   await page.close();
  }
  // Exercise native HTMX refresh + dialog open/Done/Cancel without server writes.
  const page=await browser.newPage({viewport:{width:960,height:1000}});page.on('pageerror',e=>errors.push(e.message));
  await page.clock.install();
  let refreshes=0,opens=0,puts=0,deletes=0,removedRoute=0,mode='0';
  const names=['gps-success','gps-waiting','pc-disabled'];
  await page.route('**/*',async route=>{
   const req=route.request(),p=new URL(req.url()).pathname;
   if(p==='/')return route.fulfill({contentType:'text/html',body:fs.readFileSync(path.join(output,'gps-success.html'),'utf8').replace('</head>','<script src="/htmx.js"></script></head>')});
   if(p==='/htmx.js')return route.fulfill({contentType:'application/javascript',body:fs.readFileSync(path.join(output,'htmx.min.js'))});
   if(p==='/u-health') {const name=['gps-waiting','gps-unplugged-fixture','gps-malformed'][refreshes++];assert.ok(name);return route.fulfill({contentType:'text/html',body:fs.readFileSync(path.join(output,name+'-partial.html'))});}
   if(p==='/u-time-status'){removedRoute++;throw new Error('removed dialog refresh route requested');}
   if(p==='/status/e/time') {
    if(req.method()==='PUT'){mode=new URLSearchParams(req.postData()).get('ntp_mode');assert.equal(mode,'1');puts++;return route.fulfill({body:''});}
    if(req.method()==='DELETE'){mode='0';deletes++;return route.fulfill({body:''});}
    const name=names[opens++];assert.ok(name);
    let body=fs.readFileSync(path.join(output,name+'-popup.html'),'utf8');
    if(mode==='1')body=body.replace('value="0" selected','value="0"').replace('value="1" >','value="1" selected>');
    return route.fulfill({contentType:'text/html',body});
   }
   throw new Error(`Unexpected request: ${req.method()} ${p}`);
  });
  await page.goto('http://time-ui.test/');
  await page.waitForFunction(()=>window.htmx);
  await page.locator('#health .ctrl').click();await page.clock.runFor(100);
  await page.locator('#ctrl-modal .time-status-details').first().waitFor();
  const initial=await page.locator('.time-status-details').allTextContents();
  const put=page.waitForResponse(r=>r.request().method()==='PUT');await page.locator('[name=ntp_mode]').selectOption('1');await put;
  for(let i=0;i<3;i++)await page.clock.fastForward(30100);
  assert.equal(refreshes,3);assert.equal(opens,1);assert.equal(removedRoute,0);assert.equal(puts,1);
  assert.equal(await page.locator('[name=ntp_mode]').inputValue(),'1');assert.deepEqual(await page.locator('.time-status-details').allTextContents(),initial,'dialog remains a snapshot during health refreshes');
  await page.locator('#dialog-done').click();await page.clock.runFor(500);assert.ok(await page.locator('#ctrl-modal').evaluate(e=>!e.open));assert.equal(deletes,0);
  await page.locator('#health .ctrl').click();await page.clock.runFor(100);await page.locator('#ctrl-modal .time-status-details').first().waitFor();
  assert.equal(opens,2);assert.equal(await page.locator('[name=ntp_mode]').inputValue(),'1');
  assert.ok((await page.locator('.time-status-details').allTextContents()).join('').includes('not verified'));
  const deleted=page.waitForResponse(r=>r.request().method()==='DELETE');await page.locator('#dialog-cancel').click();await deleted;await page.clock.runFor(500);
  assert.ok(await page.locator('#ctrl-modal').evaluate(e=>!e.open));assert.equal(deletes,1);
  await page.locator('#health .ctrl').click();await page.clock.runFor(100);await page.locator('#ctrl-modal').getByText('Local PC',{exact:true}).waitFor();
  assert.equal(opens,3);assert.equal(await page.locator('[name=ntp_mode]').inputValue(),'0');
  await page.locator('#dialog-done').click();await page.clock.runFor(500);assert.equal(deletes,1);assert.equal(removedRoute,0);
  assert.deepEqual(errors,[]);
  const summary={statusViews:rows.length,popupViews:popupRows.length,caseCount:cases.length,rows,popupRows,contrastIssues,contrastMeasurements,
   nativeInteractions:{healthRefreshes:refreshes,dialogOpens:opens,interceptedSettingsPuts:puts,cancelDeletes:deletes,removedRouteRequests:removedRoute,staticDialog:true,pendingSettingsPreserved:true,doneCancel:true},pageErrors:errors};
  fs.writeFileSync(path.join(output,'browser-summary.json'),JSON.stringify(summary,null,2)+'\n');
  console.log(`PASS: ${rows.length} status + ${popupRows.length} fixed-field popup views; native refresh/Done/Cancel and static dialog verified; no page errors`);
 } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
