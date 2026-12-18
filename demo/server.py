"""Synthetic health endpoint for deployment exercises. No business operations."""
import json,os
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path not in ('/','/healthz','/readyz'):
            self.send_error(404);return
        data=json.dumps({'demo':True,'module':os.getenv('CHASSIS_MODULE','unassigned'),'role':os.getenv('CHASSIS_ROLE','unassigned'),'status':'ready'}).encode()
        self.send_response(200);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
    def log_message(self,*args):pass
if __name__=='__main__':ThreadingHTTPServer(('0.0.0.0',int(os.getenv('PORT','8080'))),Handler).serve_forever()
