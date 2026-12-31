import os
from playwright.sync_api import sync_playwright
from pathlib import Path
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROMIUM'),args=['--no-sandbox'])
 p=b.new_page(viewport={'width':360,'height':800})
 p.set_default_timeout(2500)
 errors=[]
 p.on('pageerror',lambda e: errors.append(str(e)))
 p.on('dialog',lambda d:d.accept())
 p.goto(Path('index.html').resolve().as_uri())
 p.evaluate("""localStorage.setItem('nala360-edilizia',JSON.stringify({cliente:'Vecchio',voci:[]}))""")
 p.reload()
 print(errors)
 p.fill('#setup-ditta','Demo')
 p.click('#setup button')
 assert 'Vecchio' in p.inner_text('#archive')
 def width():
  assert p.evaluate('document.documentElement.scrollWidth <= innerWidth')
 width()
 p.click('.tiles button')
 p.fill('#cliente','Cliente prova')
 p.click('#sample')
 p.click('button[onclick="parseNotes()"]')
 assert '880' in p.inner_text('#totale')
 p.select_option('#state','In corso')
 p.fill('#progress','40')
 p.locator('#business summary').nth(1).click()
 p.fill('#paid0','200')
 p.fill('#pct0','55')
 assert not p.evaluate('salva()')
 p.fill('#pct0','60')
 p.locator('#business summary').nth(2).click()
 p.click('#newCost')
 p.locator('.expense input').first.fill('Costo segreto')
 p.locator('.expense input').nth(2).fill('100')
 p.select_option('.expense select','Pagato')
 p.fill('#tax','10')
 assert '692' in p.inner_text('#margin')
 width()
 p.evaluate('window.print=()=>{}')
 p.evaluate('exportPDF()')
 pdf=p.text_content('#paper')
 print(pdf,errors)
 assert '528' in pdf and 'segreto' not in pdf
 p.reload()
 assert '100,00' in p.inner_text('#cash') and '680' in p.inner_text('#stats')
 for i,field in [(1,'place'),(2,'course')]:
  p.locator('.tiles button').nth(i).click()
  p.fill('#cliente','Prova')
  p.fill('#'+field,'Sala')
  assert p.evaluate('salva()')
  p.reload()
 assert p.locator('#archive .item').count()==4
 p.select_option('#scope','Cantieri attivi')
 assert p.locator('#archive .item').count()==1
 p.click('#archive button')
 assert p.input_value('#progress')=='40'
 p.reload()
 assert not errors,errors
 print('OK')
 p.evaluate("""() => {
 window.remote=[]
 window.fetch=async (url, opts)=>{
 const result=data=>({status:200,ok:true,json:async()=>data})
 if(url.includes('token?'))return result({access_token:'test'})
 if(url.includes('nala_team_v3'))return result([{team:'test'}])
 if(opts.method==='GET')return result(structuredClone(remote))
 const row=JSON.parse(opts.body)
 if(opts.method==='POST') remote.push(row)
 else Object.assign(remote.find(x=>x.id===row.payload.id),row)
 return result([row])
 }
 }""")
 p.locator('#home summary').last.click()
 p.click('#login')
 p.click('#sync')
 print(p.inner_text('#syncMsg'))
 assert p.evaluate('remote.length')==2
 p.evaluate("remote[0].rev++; remote[0].payload.cliente='Remoto'")
 p.click('#sync')
 assert 'Remoto' in p.inner_text('#archive')
 p.click('#archive button')
 p.fill('#cliente','Locale')
 assert p.evaluate('salva()')
 p.evaluate("mostra('home'); remote[0].rev++")
 p.click('#sync')
 assert 'Conflitti' in p.inner_text('#syncMsg')
 assert 'Locale' in p.inner_text('#archive')
 assert not errors,errors
 print('Sync mock OK')
