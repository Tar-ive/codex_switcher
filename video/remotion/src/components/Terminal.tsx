import React from 'react';
import {interpolate, useCurrentFrame, useVideoConfig, Easing} from 'remotion';

export const Terminal: React.FC<{lines: string[]; title?: string}> = ({lines, title = 'bash'}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const typed = (s: string, idx: number) => {
    const start = idx * fps * 1.2; // 1.2s per line
    const end = start + fps * 1.2;
    const progress = Math.max(0, Math.min(1, (frame - start) / (end - start)));
    const chars = Math.ceil(progress * s.length);
    return s.slice(0, chars);
  };

  return (
    <div style={{
      width:'100%', maxWidth: 1200,
      background:'#0b1220', color:'#d1d5db', border:'1px solid #1f2937',
      borderRadius:12, overflow:'hidden', boxShadow:'0 10px 30px rgba(0,0,0,0.35)'
    }}>
      <div style={{display:'flex', alignItems:'center', gap:8, padding:'10px 14px', background:'#0a0f1a', borderBottom:'1px solid #1f2937'}}>
        <div style={{width:12, height:12, borderRadius:6, background:'#ef4444'}}/>
        <div style={{width:12, height:12, borderRadius:6, background:'#f59e0b'}}/>
        <div style={{width:12, height:12, borderRadius:6, background:'#22c55e'}}/>
        <div style={{marginLeft:8, color:'#9ca3af', fontSize:14}}>{title}</div>
      </div>
      <div style={{padding:18, fontFamily:'ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, "Liberation Mono", "Courier New", monospace', fontSize:24, lineHeight:1.6}}>
        {lines.map((l, i) => {
          const t = typed(l, i);
          // Cursor blink
          const blink = Math.floor(frame / (fps/2)) % 2 === 0 ? '░' : ' ';
          const isActive = frame < (i+1) * fps * 1.2;
          return (
            <div key={i}>
              <span style={{color:'#60a5fa'}}>$</span> {t}{isActive ? blink : ''}
            </div>
          );
        })}
      </div>
    </div>
  );
};

