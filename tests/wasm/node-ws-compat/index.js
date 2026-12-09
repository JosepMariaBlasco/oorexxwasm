/*----------------------------------------------------------------------------*/
/*                                                                            */
/* Copyright (c) 2026 Rexx Language Association. All rights reserved.         */
/*                                                                            */
/* This program and the accompanying materials are made available under       */
/* the terms of the Common Public License v1.0 which accompanies this         */
/* distribution. A copy is also available at the following address:           */
/* https://www.oorexx.org/license.html                                        */
/*                                                                            */
/* Redistribution and use in source and binary forms, with or                 */
/* without modification, are permitted provided that the following            */
/* conditions are met:                                                        */
/*                                                                            */
/* Redistributions of source code must retain the above copyright             */
/* notice, this list of conditions and the following disclaimer.              */
/* Redistributions in binary form must reproduce the above copyright          */
/* notice, this list of conditions and the following disclaimer in            */
/* the documentation and/or other materials provided with the distribution.   */
/*                                                                            */
/* Neither the name of Rexx Language Association nor the names                */
/* of its contributors may be used to endorse or promote products             */
/* derived from this software without specific prior written permission.      */
/*                                                                            */
/* THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS        */
/* "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT          */
/* LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS          */
/* FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT   */
/* OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,      */
/* SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED   */
/* TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA,        */
/* OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY     */
/* OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING    */
/* NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS         */
/* SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.               */
/*                                                                            */
/*----------------------------------------------------------------------------*/
'use strict';
// Minimal client-only compatibility layer for Emscripten SOCKFS under Node 22.
// Emscripten calls require('ws'); Node 22 already has a WHATWG WebSocket client.
const NativeWebSocket = globalThis.WebSocket;
if (typeof NativeWebSocket !== 'function') throw new Error('Node built-in WebSocket unavailable');
class WsCompat {
  constructor(url, protocols) { this._ws = new NativeWebSocket(url, protocols); }
  static get CONNECTING(){return NativeWebSocket.CONNECTING} static get OPEN(){return NativeWebSocket.OPEN}
  static get CLOSING(){return NativeWebSocket.CLOSING} static get CLOSED(){return NativeWebSocket.CLOSED}
  get CONNECTING(){return NativeWebSocket.CONNECTING} get OPEN(){return NativeWebSocket.OPEN}
  get CLOSING(){return NativeWebSocket.CLOSING} get CLOSED(){return NativeWebSocket.CLOSED}
  get readyState(){return this._ws.readyState} get url(){return this._ws.url}
  set binaryType(v){this._ws.binaryType=v} get binaryType(){return this._ws.binaryType}
  send(data){return this._ws.send(data)} close(...args){return this._ws.close(...args)}
  on(event, handler) {
    if (event === 'message') this._ws.addEventListener('message', async ev => {
      let d=ev.data;
      if (d instanceof ArrayBuffer) handler(Buffer.from(d), true);
      else if (ArrayBuffer.isView(d)) handler(Buffer.from(d.buffer,d.byteOffset,d.byteLength), true);
      else if (typeof d === 'string') handler(Buffer.from(d), false);
      else if (d?.arrayBuffer) handler(Buffer.from(await d.arrayBuffer()), true);
    });
    else if (event === 'open') this._ws.addEventListener('open', ()=>handler());
    else if (event === 'close') this._ws.addEventListener('close', ()=>handler());
    else if (event === 'error') this._ws.addEventListener('error', ev=>handler(ev));
    return this;
  }
}
// Listening sockets are not supported (as in the browser): make SOCKFS's
// listen() fail with EOPNOTSUPP instead of crashing the runtime with
// "WebSocketServer is not a constructor".  Emscripten's syscall wrappers turn
// an exception named ErrnoError into -errno.
class WsServerUnsupported {
  constructor() { const e = new Error('listening sockets are not supported'); e.name = 'ErrnoError'; e.errno = 138; throw e; }
}
WsCompat.Server = WsServerUnsupported;
module.exports=WsCompat;
