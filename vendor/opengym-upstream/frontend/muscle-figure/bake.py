# Stores the frames a page of the viewer posts: POST /<male|female>/<clip>. Usage: bake.py <repo> <count>; stops after that many.
import http.server,sys,os,zlib,json
R=sys.argv[1]; n=0
class H(http.server.BaseHTTPRequestHandler):
    def do_OPTIONS(s): s.send_response(204); s.send_header('Access-Control-Allow-Origin','*'); s.end_headers()
    def do_POST(s):
        global n
        body,clip=s.path.strip('/').split('/'); assert body in('male','female') and clip.isidentifier()
        d=json.loads(s.rfile.read(int(s.headers['Content-Length'])))
        f=R+'/motion/'+('female/' if body=='female' else '')+'redfit'; os.makedirs(f,exist_ok=True)
        c=zlib.compressobj(9,zlib.DEFLATED,-15); open(f'{f}/{clip}.json.deflate','wb').write(c.compress(json.dumps(d,separators=(',',':')).encode())+c.flush())
        n+=1; s.send_response(200); s.send_header('Access-Control-Allow-Origin','*'); s.end_headers()
    def log_message(s,*a): pass
h=http.server.HTTPServer(('127.0.0.1',4198),H)
while n<int(sys.argv[2]): h.handle_request()
print('done')
