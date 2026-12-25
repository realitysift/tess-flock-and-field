#!/usr/bin/env python3
"""Serve a web export, open it in Simulator Safari and report what is on screen.
usage: ios_probe.py ROOT LABEL SECONDS [query]"""
import sys,os,json,time,threading,subprocess,http.server,functools
from PIL import Image,ImageChops
root,label,secs=sys.argv[1],sys.argv[2],int(sys.argv[3]); query=sys.argv[4] if len(sys.argv)>4 else ''
HOOK=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'ios_hook.js')).read()
log=[]
class H(http.server.SimpleHTTPRequestHandler):
    def do_POST(s):
        t=s.rfile.read(int(s.headers['content-length'])).decode('utf8','replace'); log.append(t); print('  [page]',t[:600],flush=True); s.send_response(204); s.end_headers()
    def do_GET(s):
        if s.path.split('?')[0] in('/','/index.html'):
            b=open(root+'/index.html').read().replace('<head>','<head><script>'+HOOK+'</script>',1).encode()
            s.send_response(200); s.send_header('content-type','text/html'); s.send_header('content-length',str(len(b))); s.end_headers(); s.wfile.write(b); return
        super().do_GET()
    def log_message(s,*a): pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(H,directory=root)); port=srv.server_port
threading.Thread(target=srv.serve_forever,daemon=True).start()
def shot(n):
    f=f'/tmp/{label}-{n}.png'; subprocess.run(['xcrun','simctl','io','booted','screenshot',f],check=True,capture_output=True); im=Image.open(f).convert('RGB'); w,h=im.size
    return im.crop((0,int(h*.12),w,int(h*.84)))   # leave out Safari's own bars
print('==',label,flush=True)
subprocess.run(['xcrun','simctl','openurl','booted',f'http://127.0.0.1:{port}/?{query}'],check=True)
prev=None
for n in range(secs//10):
    time.sleep(10); im=shot(n); cols=len(set(im.resize((160,160)).getdata()))
    moved=0 if prev is None else sum(1 for p in ImageChops.difference(im,prev).convert('L').resize((160,160)).getdata() if p>4); prev=im
    print(f'{label} t={n*10+10}s colours={cols} changed={moved}',flush=True)
g=prev.resize((10,14),Image.BOX)
for y in range(14): print('   '+' '.join('%02x%02x%02x'%g.getpixel((x,y)) for x in range(10)))
