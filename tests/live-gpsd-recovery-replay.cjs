// Actual hub5 outage/recovery HTTP snapshots, fully intercepted; no live writes.
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright-core');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root=path.resolve(process.env.GPS_OUTPUT),read=n=>fs.readFileSync(path.join(root,n));
const resources=JSON.parse(read('http-resources.json'));
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const rows=[],errors=[];
 try{
  for(const width of [375,960])for(const theme of ['light','dark','color-blind','high-contrast']){
   const page=await browser.newPage({viewport:{width,height:1000}});await page.clock.install();
   page.on('pageerror',e=>errors.push(e.message));let phase='outage',healthRequests=0;
   await page.route('**/*',route=>{
    const req=route.request(),p=new URL(req.url()).pathname;
    if(p==='/a/status')return route.fulfill({contentType:'text/html',body:read(width<768?'live-mobile.html':'live-desktop.html')});
    if(p==='/a/u-health'){healthRequests++;return route.fulfill({contentType:'text/html',body:read(`gpsd-${phase}-health.html`)});}
    if(p==='/a/status/e/time'){
     if(req.method()==='DELETE')return route.fulfill({body:''});
     assert.equal(req.method(),'GET');return route.fulfill({contentType:'text/html',body:read(`gpsd-${phase}-popup.html`)});
    }
    if(p==='/a/whoami')return route.fulfill({contentType:'application/json',body:'{"authenticated":true}'});
    if(resources[p])return route.fulfill({contentType:p.endsWith('.css')?'text/css':p.endsWith('.svg')?'image/svg+xml':'application/javascript',body:read(resources[p])});
    return route.abort();
   });
   await page.goto('http://hub5-recovery-replay.test/a/status');
   await page.addStyleTag({content:read(`http-resources/theme-${theme}.css`).toString()});
   let refresh=page.waitForResponse(r=>new URL(r.url()).pathname==='/a/u-health');
   await page.clock.runFor(30100);await refresh;
   const health=page.locator('#health');await health.locator('.time-sync-status.error').waitFor();
   assert.equal((await health.locator('.time-sync-status').innerText()).trim(),'ERROR · GPS');
   await health.screenshot({path:path.join(root,`hub5-gpsd-outage-${theme}-${width}.png`)});
   await health.locator('.ctrl').click();await page.locator('.time-status-details .i').first().waitFor();
   // Let the native navigation's 200ms showModal fallback settle before Cancel.
   await page.clock.runFor(250);
   const values=page.locator('.time-status-details .i div:first-child');assert.equal(await values.count(),12);
   assert.equal(await values.nth(1).textContent(),'GPS clock update succeeded');
   assert.equal(await values.nth(6).textContent(),'GPS receiver connection failed');
   const history=await values.nth(2).textContent();
   if(theme==='light')await page.locator('#ctrl-modal').screenshot({path:path.join(root,`hub5-gpsd-outage-popup-${width}.png`)});
   let canceled=page.waitForResponse(r=>r.request().method()==='DELETE');await page.locator('#dialog-cancel').click();await canceled;
   await page.waitForFunction(()=>!document.body.classList.contains('htmx-request'));
   await page.clock.runFor(500);assert.ok(await page.locator('#ctrl-modal').evaluate(e=>!e.open));
   phase='recovered';refresh=page.waitForResponse(r=>new URL(r.url()).pathname==='/a/u-health');
   await page.clock.runFor(30100);await refresh;await health.locator('.time-sync-status.locked').waitFor();
   assert.equal((await health.locator('.time-sync-status').innerText()).trim(),'LOCKED · GPS');
   await health.locator('.ctrl').click();await values.first().waitFor();
   assert.equal(await values.nth(2).textContent(),history,'outage recovery must not invent synchronization history');
   assert.equal(await values.nth(6).textContent(),'GPS locked (3D fix)');
   rows.push({width,theme,healthRequests,historyPreserved:true,errorAndRecovery:true});await page.close();
  }
  assert.deepEqual(errors,[]);
  fs.writeFileSync(path.join(root,'gpsd-recovery-browser-summary.json'),JSON.stringify({scope:'fully intercepted actual hub5 GPSD outage/recovery HTTP replay',pairs:rows.length,rows,pageErrors:errors},null,2)+'\n');
  console.log(`PASS: ${rows.length} actual GPSD outage/recovery HTTP replay pairs; receiver failure separate from successful clock history`);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
