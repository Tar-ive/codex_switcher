import React from 'react';
import {interpolate, useCurrentFrame, useVideoConfig, Easing} from 'remotion';

type Page = 'login' | 'authorize' | 'callback' | 'success';

export const BrowserMock: React.FC<{url: string; page: Page; title?: string}> = ({url, page, title = 'Browser'}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const appear = interpolate(frame, [0, fps], [0, 1], {easing: Easing.out(Easing.cubic)});
  const y = interpolate(frame, [0, fps], [30, 0], {easing: Easing.out(Easing.cubic)});

  return (
    <div style={{
      width:'100%', maxWidth: 1200,
      background:'#0e1525', color:'#e5e7eb', border:'1px solid #1f2937',
      borderRadius:12, overflow:'hidden', transform:`translateY(${y}px)`, opacity:appear, boxShadow:'0 10px 30px rgba(0,0,0,0.35)'
    }}>
      <div style={{display:'flex', alignItems:'center', gap:8, padding:'10px 14px', background:'#0a0f1a', borderBottom:'1px solid #1f2937'}}>
        <div style={{width:12, height:12, borderRadius:6, background:'#ef4444'}}/>
        <div style={{width:12, height:12, borderRadius:6, background:'#f59e0b'}}/>
        <div style={{width:12, height:12, borderRadius:6, background:'#22c55e'}}/>
        <div style={{marginLeft:12, flex:1, background:'#111827', color:'#cbd5e1', borderRadius:6, padding:'6px 10px', fontSize:14}}>{url}</div>
      </div>
      <div style={{padding:28, minHeight:420, display:'flex', alignItems:'center', justifyContent:'center'}}>
        {page === 'login' && (
          <div style={{textAlign:'center'}}>
            <div style={{fontSize:34, fontWeight:800, marginBottom:10}}>Codex Login (Demo)</div>
            <div style={{opacity:0.8, marginBottom:30}}>Sign in to continue to Codex CLI</div>
            <div style={{display:'grid', gap:14, width:480}}>
              <input placeholder="Email" style={field} />
              <input placeholder="Password" type="password" style={field} />
              <button style={primaryBtn}>Continue</button>
            </div>
          </div>
        )}
        {page === 'authorize' && (
          <div style={{textAlign:'center'}}>
            <div style={{fontSize:34, fontWeight:800, marginBottom:10}}>Authorize Codex</div>
            <div style={{opacity:0.8, marginBottom:30}}>Grant access to your account for CLI</div>
            <div style={{display:'flex', gap:16, justifyContent:'center'}}>
              <button style={secondaryBtn}>Cancel</button>
              <button style={primaryBtn}>Authorize</button>
            </div>
          </div>
        )}
        {page === 'callback' && (
          <div style={{textAlign:'center'}}>
            <div style={{fontSize:34, fontWeight:800, marginBottom:10}}>Redirecting…</div>
            <div style={{opacity:0.8}}>http://localhost:1455/callback?code=…</div>
          </div>
        )}
        {page === 'success' && (
          <div style={{textAlign:'center'}}>
            <div style={{fontSize:34, fontWeight:800, marginBottom:10}}>Login successful</div>
            <div style={{opacity:0.8}}>You may now return to the terminal</div>
          </div>
        )}
      </div>
    </div>
  );
};

const field: React.CSSProperties = {
  background:'#0b1220', border:'1px solid #1f2937', padding:'12px 14px', borderRadius:8, color:'#e5e7eb', outline:'none'
};
const primaryBtn: React.CSSProperties = {
  background:'#2563eb', border:'1px solid #1d4ed8', padding:'12px 16px', borderRadius:8, color:'white', fontWeight:700, cursor:'default'
};
const secondaryBtn: React.CSSProperties = {
  background:'#111827', border:'1px solid #1f2937', padding:'12px 16px', borderRadius:8, color:'#e5e7eb', fontWeight:700, cursor:'default'
};

