const {chromium,expect}=require('@playwright/test');
const fs=require('node:fs');
(async()=>{
 const browser=await chromium.launch({headless:true});
 try {
  const page=await browser.newPage({viewport:{width:1440,height:1000}});
  const errors=[]; page.on('pageerror',e=>errors.push(e.message));
  let profiles=[{id:1,name:'Home',avatar:'ember'},{id:2,name:'Alex',avatar:'ocean'},{id:3,name:'Sam',avatar:'iris'}];
  const seen=[],commands=[];
  await page.route('**/api/profiles',async r=>{
   if(r.request().method()==='POST'){
    const body=r.request().postDataJSON();
    profiles.push({id:profiles.length+1,...body});return r.fulfill({status:201,json:profiles.at(-1)});
   }
   return r.fulfill({json:profiles});
  });
  await page.route('**/api/profiles/*',r=>{
   const id=+r.request().url().split('/').pop(),body=r.request().postDataJSON();
   profiles=profiles.map(p=>p.id===id?{id,...body}:p);
   return r.fulfill({json:profiles.find(p=>p.id===id)});
  });
  const episode=(id,n,pos=0)=>({id,title:'Episode '+n,kind:'episode',show_title:'The Office',season_number:2,episode_number:n,duration:1200,resume_position:pos,completed:false});
  await page.route('**/api/library/browse',r=>{
   const id=+r.request().headers()['x-media-profile'];seen.push(id);
   const episodes=[episode(10,5,id===1?250:0),episode(11,6,0)];
   return r.fulfill({json:[{id:'show-office',title:'The Office',kind:'show',genres:['Comedy'],season_count:1,episode_count:2,continue_watching:true,history_updated_at:'2026-01-01',resume_episode:episodes[id===1?0:1],seasons:[{number:2,title:'Season 2',episodes}]}]});
  });
  await page.route('**/api/history',r=>r.fulfill({json:+r.request().headers()['x-media-profile']===1?[{movie_id:10,position:250,duration:1200,updated_at:'2026-01-01'}]:[]}));
  await page.route('**/api/cast/status',r=>r.fulfill({json:{state:'IDLE',connected:true}}));
  await page.route('**/api/cast/play',r=>{commands.push(r.request().postDataJSON());return r.fulfill({json:{state:'PLAYING',active:true,profile_id:commands.at(-1).profile_id}});});
  await page.goto(process.env.WEB_TEST_URL||'http://127.0.0.1:8099/web/');
  await expect(page.locator('#profiles')).toBeVisible();
  await expect(page.getByRole('button',{name:'Watch as Home',exact:true})).toBeFocused();
  fs.mkdirSync('dist',{recursive:true});
  await page.screenshot({path:'dist/profiles-desktop.png'});
  await page.setViewportSize({width:390,height:844});
  expect(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth)).toBe(true);
  await page.screenshot({path:'dist/profiles-phone.png'});
  await page.getByRole('button',{name:'Watch as Home',exact:true}).click();
  await expect(page.locator('#hero-play')).toHaveText('▶ Resume on TV');
  await page.locator('#profile-switch').click();
  await page.getByRole('button',{name:'Watch as Alex',exact:true}).click();
  await expect(page.locator('#hero-play')).toHaveText('Next Episode');
  await page.locator('#hero-play').click();
  await expect.poll(()=>commands.length).toBe(1);
  expect(commands[0].profile_id).toBe(2);expect(commands[0].movie_id).toBe(11);
  await page.locator('#profile-switch').click();
  await page.getByRole('button',{name:'Add profile',exact:true}).click();
  await page.locator('#profile-name').fill('Jordan');
  await page.getByRole('button',{name:'forest avatar',exact:true}).click();
  await page.getByRole('button',{name:'Save profile',exact:true}).click();
  await expect(page.locator('#profile-current-name')).toHaveText('Jordan');
  await page.locator('#profile-switch').click();
  await page.getByRole('button',{name:'Manage profiles',exact:true}).click();
  await page.getByRole('button',{name:'Edit Jordan',exact:true}).click();
  await page.locator('#profile-name').fill('Taylor');
  await page.getByRole('button',{name:'Save profile',exact:true}).click();
  await expect(page.getByRole('button',{name:'Edit Taylor',exact:true})).toBeVisible();
  await page.getByRole('button',{name:'Done',exact:true}).click();
  await page.getByRole('button',{name:'Watch as Taylor',exact:true}).click();
  await page.reload();
  await expect(page.getByRole('button',{name:'Watch as Taylor',exact:true})).toBeFocused();
  expect(seen).toContain(1);expect(seen).toContain(2);expect(errors).toEqual([]);
  console.log('PASS: Profile chooser, phone/desktop layout, creation, avatars, editing, remembered focus and isolated Cast launch');
 } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exit(1);});
