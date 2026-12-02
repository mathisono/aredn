// Fully intercepted replay of fresh native HTTP/CSS; no live browser/node writes.
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright-core');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root=path.resolve(process.env.GPS_OUTPUT),resources=JSON.parse(fs.readFileSync(path.join(root,'http-resources.json')));
const read=name=>fs.readFileSync(path.join(root,name));
const captions=['clock source','last clock update','last synchronization','synchronization age','connection','receiver','receiver status','last observation','server','update mode','stratum','last observation'];
function contrast(a,b){const lum=s=>(s.match(/[\d.]+/g)||[]).slice(0,3).map(Number).map(x=>x/255).map(x=>x<=.04045?x/12.92:((x+.055)/1.055)**2.4).reduce((n,x,i)=>n+x*[.2126,.7152,.0722][i],0);const x=lum(a),y=lum(b);return(Math.max(x,y)+.05)/(Math.min(x,y)+.05);}
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM||'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const rows=[],contrastIssues=[],contrastMeasurements=[],errors=[];
 try{
  for(const width of [320,375,768,960])for(const theme of ['light','dark','color-blind','high-contrast']){
   const page=await browser.newPage({viewport:{width,height:1000}});page.on('pageerror',e=>errors.push(e.message));await page.clock.install();
   let healthRefreshes=0,opens=0,removedRoute=0,cancels=0;const requests=[];
   await page.route('**/*',route=>{
    const req=route.request(),p=new URL(req.url()).pathname;requests.push(req.method()+' '+p);
    if(p==='/a/status')return route.fulfill({contentType:'text/html',body:read(width<768?'live-mobile.html':'live-desktop.html')});
    if(p==='/a/status/e/time'){
     if(req.method()==='DELETE'){cancels++;return route.fulfill({body:''});}
     assert.equal(req.method(),'GET','no live replay settings writes');
     return route.fulfill({contentType:'text/html',body:read(opens++?'live-popup-reopened.html':'live-popup.html')});
    }
    if(p==='/a/u-health'){healthRefreshes++;return route.fulfill({contentType:'text/html',body:read('live-health-reopened.html')});}
    if(p==='/a/u-time-status'){removedRoute++;throw new Error('removed route requested');}
    if(p==='/a/whoami')return route.fulfill({contentType:'application/json',body:'{"authenticated":true}'});
    if(resources[p])return route.fulfill({contentType:p.endsWith('.css')?'text/css':p.endsWith('.svg')?'image/svg+xml':'application/javascript',body:read(resources[p])});
    return route.abort();
   });
   await page.goto('http://hub5-http-replay.test/a/status');
   await page.addStyleTag({content:read('http-resources/theme-'+theme+'.css').toString()});
   const health=page.locator('#health');await health.locator('.time-sync-status').waitFor();
   assert.equal(await health.locator('.time-sync-source,.time-sync-detail').count(),0);
   assert.ok(!(await health.innerText()).includes('Source:'));
   const timezone=await health.locator('.time-zone').textContent();assert.equal(timezone,timezone.toUpperCase());
   const styles=await page.evaluate(()=>{const a=getComputedStyle(document.querySelector('#health .ctrl>.t')),b=getComputedStyle(document.querySelector('.time-zone'));return ['fontSize','fontFamily','fontWeight','color'].map(k=>[a[k],b[k]]);});
   for(const [a,b]of styles)assert.equal(a,b);
   const clock=await health.locator('.time-value').boundingBox(),zone=await health.locator('.time-zone').boundingBox(),lock=await health.locator('.time-sync-status').boundingBox();
   assert.ok(clock.x+clock.width<=zone.x+.5&&zone.x+zone.width<=lock.x+.5&&lock.x+lock.width<=width+.5);
   assert.ok(Math.max(clock.y,zone.y,lock.y)<Math.min(clock.y+clock.height,zone.y+zone.height,lock.y+lock.height),'actual HTTP clock/timezone/lock share a line');
   for(const badge of await health.locator('.time-sync-status,.gps-lock-status').all()){
    const box=await badge.boundingBox();assert.ok(box.x>=0&&box.x+box.width<=width);
    assert.equal(await badge.evaluate(e=>getComputedStyle(e).borderRadius),'5px');
    const c=await badge.evaluate(e=>({fg:getComputedStyle(e).color,bg:getComputedStyle(e).backgroundColor}));const ratio=contrast(c.fg,c.bg);assert.ok(ratio>=4.5,`${theme} badge contrast ${ratio}`);contrastMeasurements.push({width,theme,scope:'status badge',ratio,...c});
   }
   if([375,960].includes(width))await health.screenshot({path:path.join(root,`hub5-http-status-${theme}-${width}.png`)});
   await health.locator('.ctrl').click();await page.clock.runFor(100);
   const cells=page.locator('.time-status-details .i');await cells.first().waitFor();assert.equal(await cells.count(),12);
   assert.deepEqual(await cells.locator('div:last-child').allTextContents(),captions);
   for(const cell of await cells.all())for(const child of await cell.locator('div').all()){
    const rects=await child.evaluate(e=>{const r=document.createRange();r.selectNodeContents(e);return[...r.getClientRects()].map(x=>({left:x.left,right:x.right}));});
    for(const r of rects)assert.ok(r.left>=-.5&&r.right<=width+.5,`clipped text ${width} ${theme}`);
   }
   for(const selector of ['.time-status-details .i div:first-child','.time-status-details .i div:last-child']){
    const colors=await page.locator(selector).first().evaluate(e=>({fg:getComputedStyle(e).color,bg:getComputedStyle(document.querySelector('#ctrl-modal')).backgroundColor}));
    const ratio=contrast(colors.fg,colors.bg);
    assert.ok(ratio>=4.5,`${theme} diagnostic contrast ${ratio}`);contrastMeasurements.push({width,theme,selector,ratio,...colors});
    if(ratio<4.5&&!contrastIssues.some(x=>x.theme===theme&&x.selector===selector))contrastIssues.push({theme,selector,ratio,...colors});
   }
   const initial=await page.locator('.time-status-details').allTextContents();
   if([375,960].includes(width))await page.locator('#ctrl-modal').screenshot({path:path.join(root,`hub5-http-popup-${theme}-${width}.png`)});
   const refresh=page.waitForResponse(r=>new URL(r.url()).pathname==='/a/u-health',{timeout:5000});
   await page.clock.runFor(30100);
   try{await refresh;}catch(e){fs.writeFileSync(path.join(root,'http-replay-debug.json'),JSON.stringify({width,theme,requests,visibility:await page.evaluate(()=>document.visibilityState)},null,2));throw e;}
   assert.ok(healthRefreshes>=1);assert.equal(opens,1);
   assert.deepEqual(await page.locator('.time-status-details').allTextContents(),initial);
   await page.locator('#dialog-done').click();await page.clock.runFor(500);assert.ok(await page.locator('#ctrl-modal').evaluate(e=>!e.open));assert.equal(cancels,0);
   await health.locator('.ctrl').click();await page.clock.runFor(100);await cells.first().waitFor();assert.equal(opens,2);
   const snapshotChanged=JSON.stringify(initial)!==JSON.stringify(await page.locator('.time-status-details').allTextContents());
   const canceled=page.waitForResponse(r=>r.request().method()==='DELETE');await page.locator('#dialog-cancel').click();await canceled;await page.clock.runFor(500);
   assert.ok(await page.locator('#ctrl-modal').evaluate(e=>!e.open));assert.equal(cancels,1);assert.equal(removedRoute,0);
   rows.push({width,theme,timezone,fields:12,healthRefreshes,opens,removedRoute,doneCancel:true,staticSnapshot:true,snapshotChanged,passed:true});
   await page.close();
  }
  assert.deepEqual(errors,[]);
  fs.writeFileSync(path.join(root,'http-replay-summary.json'),JSON.stringify({scope:'offline replay of fresh actual HUB-5 native HTTP/CSS; no live settings writes',statusViews:rows.length,popupViews:rows.length,rows,contrastIssues,contrastMeasurements,pageErrors:errors},null,2)+'\n');
  console.log(`PASS: ${rows.length} actual HTTP status/popup replay pairs; static snapshot, native health refresh and Done/Cancel; no page errors`);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
