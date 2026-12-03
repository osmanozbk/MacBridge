#!/usr/bin/env python3
"""Developer-only HTTPS/auth smoke check. No OS trust or screen capture changes."""
import base64
import os
from pathlib import Path
import re
import socket
import ssl
import subprocess
import sys
import tempfile
import time
import urllib.request

binary = Path(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory(prefix='macbridge-browser-tls-') as directory:
    root = Path(directory)
    config = root / 'cert.cnf'
    config.write_text('[req]\ndistinguished_name=dn\nx509_extensions=ext\nprompt=no\n[dn]\nCN=MacBridge loopback test\n[ext]\nsubjectAltName=IP:127.0.0.1\nbasicConstraints=critical,CA:TRUE\nkeyUsage=critical,digitalSignature,keyCertSign\nextendedKeyUsage=serverAuth\n')
    subprocess.run(['/usr/bin/openssl','req','-x509','-newkey','rsa:2048','-nodes','-days','1','-config',str(config),'-keyout',str(root/'key.pem'),'-out',str(root/'cert.pem')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    subprocess.run(['/usr/bin/openssl','x509','-in',str(root/'cert.pem'),'-outform','DER','-out',str(root/'cert.der')],check=True)
    subprocess.run(['/usr/bin/openssl','rsa','-in',str(root/'key.pem'),'-outform','DER','-out',str(root/'key.der')],check=True,stderr=subprocess.DEVNULL)
    (root/'key.der').chmod(0o600)
    env = dict(os.environ, MACBRIDGE_BROWSER_CERT_DER=str(root/'cert.der'), MACBRIDGE_BROWSER_KEY_DER=str(root/'key.der'))
    with (root/'stdout').open('w+') as log:
        process = subprocess.Popen([str(binary),'--browser-experiment','--browser-tls','--browser-port=8790'],env=env,stdout=log,stderr=log)
        try:
            token=None
            for _ in range(100):
                text=(root/'stdout').read_text()
                match=re.search(r'/#([a-f0-9]{64})',text)
                if match: token=match[1];break
                if process.poll() is not None: raise RuntimeError('TLS server startup failed: '+text)
                time.sleep(.1)
            assert token, 'TLS startup timed out: ' + (root/'stdout').read_text()
            try:
                urllib.request.urlopen('https://127.0.0.1:8790/',timeout=3)
                raise AssertionError('Untrusted certificate was accepted')
            except urllib.error.URLError as error:
                assert isinstance(error.reason, ssl.SSLCertVerificationError), repr(error)
            context=ssl.create_default_context(cafile=str(root/'cert.pem'))
            with urllib.request.urlopen('https://127.0.0.1:8790/',context=context,timeout=3) as response:
                assert response.status==200 and b'MacBridge' in response.read()
            print('HTTPS: unknown CA rejected; explicitly trusted fixture accepted, hostname verified')
            for name,capability,origin,expected in [
                ('wrong token','b'*64,'https://127.0.0.1:8790',400),
                ('wrong origin',token,'https://evil.example',400),
                ('valid',token,'https://127.0.0.1:8790',101)]:
                with socket.create_connection(('127.0.0.1',8791),timeout=3) as tcp:
                    with context.wrap_socket(tcp,server_hostname='127.0.0.1') as client:
                        key=base64.b64encode(os.urandom(16)).decode()
                        request=f'GET / HTTP/1.1\r\nHost: 127.0.0.1:8791\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\nOrigin: {origin}\r\nSec-WebSocket-Protocol: macbridge-v1, auth.{capability}\r\n\r\n'
                        client.sendall(request.encode())
                        result=client.recv(4096)
                        assert result.startswith(f'HTTP/1.1 {expected} '.encode()), (name,result.split(b'\r\n')[0])
                        print('WSS:',name,expected)
                time.sleep(.15)
            assert 'browser-active' not in (root/'stdout').read_text(), 'Capture started before decoder-ready'
            print('No ready message: no capture started; fixture credentials removed at exit')
        finally:
            process.terminate()
            try: process.wait(timeout=5)
            except subprocess.TimeoutExpired: process.kill();process.wait()
