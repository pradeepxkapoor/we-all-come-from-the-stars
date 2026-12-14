"""Bundle the printable guide, illustrations, chart and licensed fonts in one offline document.
Only links to background reading leave the document.
"""
import argparse,base64,re
from pathlib import Path
D=Path(__file__).parent.resolve()
def asset(path):
    obj=(D/path).resolve()
    assert D.parent in obj.parents
    kind={'.ttf':'font/ttf','.jpg':'image/jpeg','.svg':'image/svg+xml'}[obj.suffix]
    return 'data:'+kind+';base64,'+base64.b64encode(obj.read_bytes()).decode('ascii')
reader_style="""
@media screen{
 html,body{background:#111a1e}
 body{padding-bottom:max(44px,calc(100vh - var(--pageheight,840px) - 52px))}
 .page{zoom:var(--sheet,1);margin:16px auto 24px;box-shadow:0 2px 24px #0005;scroll-margin-top:12px}
 #folio{display:flex;position:sticky;top:0;height:52px;border-bottom:1px solid #546368;align-items:center;justify-content:center;gap:14px;z-index:5;background:#111a1ef7;color:#ecede8;font:16px Source,sans-serif}
 #folio button{appearance:none;background:none;border:0;color:#9fddd9;cursor:pointer;padding:5px 8px;font:inherit}
 #folio button[disabled]{opacity:.34;cursor:default}
 #folio button:focus-visible{outline:2px solid #9fddd9}
 #folio output{letter-spacing:.08em;font-variant-numeric:tabular-nums;text-align:center;color:#edf1ec}
 #folio .rule{height:19px;width:1px;background:#55666b}
 @media(max-width:550px){#folio{gap:2px;font-size:14px}#folio button{padding:8px}}
}
@media print{#folio{display:none}}
"""
controls="""
<nav id="folio" aria-label="Illustrated guide">
 <button id="back" aria-label="Previous page">← Back</button><output id="pageNo">01 / 12</output>
 <button id="ahead" aria-label="Next page">Next →</button><span class="rule"></span>
 <button id="fit" title="Switch between fitting the page and the width">Fit width</button>
 <button onclick="window.print()">Print</button>
</nav>
"""
reader="""
<script>
(()=>{
 const all=[...document.querySelectorAll('.page')],get=s=>document.getElementById(s);
 let wide=false;
 const index=()=>all.reduce((i,p,n)=>p.getBoundingClientRect().top<Math.min(160,innerHeight*.33)?n:i,0);
 const number=x=>String(x).padStart(2,'0');
 function sync(){
   const i=index();
   get('pageNo').value=number(i+1)+' / '+number(all.length);
   get('back').disabled=i===0;get('ahead').disabled=i===all.length-1;
 }
 function go(i){
   const p=all[Math.min(all.length-1,Math.max(0,i))];
   window.scrollBy(0,p.getBoundingClientRect().top-64);sync();
 }
 function size(){
   const i=index(),w=Math.max(250,innerWidth-28)/1344,h=Math.max(210,innerHeight-80)/840;
   const zoom=wide?w:Math.min(w,h,1.22);
   document.documentElement.style.setProperty('--sheet',zoom);
   document.documentElement.style.setProperty('--pageheight',(zoom*840)+'px');
   get('fit').textContent=wide?'Fit page':'Fit width';go(i);
 }
 get('fit').onclick=()=>{wide=!wide;size()};
 get('back').onclick=()=>go(index()-1);get('ahead').onclick=()=>go(index()+1);
 document.addEventListener('keydown',e=>{
   if(e.altKey||e.ctrlKey||e.metaKey)return;
   if(['ArrowLeft','ArrowRight','PageDown','PageUp'].includes(e.key)){
      e.preventDefault();go(index()+(['ArrowLeft','PageUp'].includes(e.key)?-1:1));
   }
 });
 addEventListener('scroll',sync,{passive:true});addEventListener('resize',size);size();
})();
</script>
"""
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('document',type=Path)
    dst=p.parse_args().document
    text=(D/'index.html').read_text('utf8')
    css=(D/'layout.css').read_text('utf8')
    css=re.sub(r"url\('([^']+)'\)",lambda m:"url('"+asset(m[1])+"')",css)
    text=re.sub('src="([^"]+)"',lambda m:'src="'+asset(m[1])+'"',text)
    text=text.replace('width=1344','width=device-width,initial-scale=1')
    text=text.replace('<link rel="stylesheet" href="layout.css">','<style>'+css+reader_style+'</style>')
    text=text.replace('<body>','<body>'+controls).replace('</body>',reader+'</body>')
    licenses='\n'.join(f.read_text(encoding='utf8') for f in [D/'OFL-SourceSans3.txt',D.parent/'data'/'OFL.txt'])
    text=text.replace('</html>','<!--\n'+licenses.replace('--','- -')+'\n-->\n</html>')
    assert text.count('<section class="page')==12
    assert text.count('src="data:')==text.count('src="')
    with dst.open('x',encoding='utf8') as file:file.write(text)
    print('Bundled 12 pages with',text.count('data:image/jpeg;'),'stills, the score chart and',text.count('data:font/ttf;'),'fonts')
if __name__=='__main__':main()
