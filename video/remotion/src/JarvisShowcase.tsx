import React from 'react';
import { Easing, Sequence, interpolate, useCurrentFrame, useVideoConfig } from 'remotion';
import { Terminal } from './components/Terminal';
import { BrowserMock } from './components/BrowserMock';

const Title: React.FC<{text: string}> = ({text}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const opacity = interpolate(frame, [0, fps], [0, 1], {easing: Easing.out(Easing.cubic)});
  const y = interpolate(frame, [0, fps], [40, 0], {easing: Easing.out(Easing.cubic)});
  return (
    <div style={{opacity, transform: `translateY(${y}px)`, fontSize: 72, fontWeight: 800}}>{text}</div>
  );
};

const Subtitle: React.FC<{text: string}> = ({text}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const opacity = interpolate(frame, [0, fps], [0, 1]);
  return (
    <div style={{opacity, fontSize: 36, color: '#cbd5e1'}}>{text}</div>
  );
};

const Code: React.FC<{lines: string[]}> = ({lines}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  return (
    <div style={{
      background: '#0b1220',
      color: '#e5e7eb',
      border: '1px solid #1f2937',
      borderRadius: 12,
      padding: 20,
      fontFamily: 'ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, \'Liberation Mono\', \'Courier New\', monospace',
      fontSize: 28,
      lineHeight: 1.5,
      boxShadow: '0 10px 30px rgba(0,0,0,0.3)'
    }}>
      {lines.map((l, i) => {
        const appear = interpolate(frame, [i * (fps * 0.2), i * (fps * 0.2) + fps * 0.5], [0, 1]);
        return <div key={i} style={{opacity: Math.max(0, Math.min(1, appear))}}>{l}</div>;
      })}
    </div>
  );
};

const Bullets: React.FC<{items: string[]}> = ({items}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  return (
    <div style={{display:'flex', flexDirection:'column', gap: 10, fontSize: 32}}>
      {items.map((t, i) => {
        const o = interpolate(frame, [i * (fps * 0.15), i * (fps * 0.15) + fps * 0.5], [0, 1]);
        const x = interpolate(frame, [i * (fps * 0.15), i * (fps * 0.15) + fps * 0.5], [20, 0], {easing: Easing.out(Easing.cubic)});
        return <div key={i} style={{opacity: o, transform: `translateX(${x}px)`}}>• {t}</div>;
      })}
    </div>
  );
};

const Scene: React.FC<{title: string; subtitle?: string; children: React.ReactNode}> = ({title, subtitle, children}) => {
  return (
    <div style={{
      width: '100%', height: '100%',
      background: 'linear-gradient(180deg, #0b1220 0%, #0a0f1a 100%)',
      color: 'white', padding: 60, display:'flex', flexDirection:'column', gap: 24
    }}>
      <Title text={title} />
      {subtitle ? <Subtitle text={subtitle} /> : null}
      <div style={{flex:1, display:'flex', alignItems:'center', justifyContent:'center'}}>
        {children}
      </div>
    </div>
  );
};

const Flow: React.FC<{repoUrl: string}> = ({repoUrl}) => {
  const {fps} = useVideoConfig();
  const seg = (seconds: number) => seconds * fps;
  return (
    <>
      <Sequence from={0} durationInFrames={seg(8)}>
        <Scene title="Codex Account Switcher" subtitle="Manage API keys & OAuth sessions">
          <Bullets items={[
            'Add multiple OpenAI/OpenRouter/Azure profiles',
            'Switch active profile for Codex CLI',
            'Snapshot and restore ~/.codex OAuth logins',
          ]} />
        </Scene>
      </Sequence>

      <Sequence from={seg(8)} durationInFrames={seg(12)}>
        <Scene title="Install & Setup">
          <Code lines={[
            '# Clone the repo',
            'git clone ' + repoUrl,
            'cd codex_switcher',
            '',
            '# Make the CLI executable',
            'chmod +x codex-account-switcher/codexswitch.sh',
            'ln -s "$PWD/codex-account-switcher/codexswitch.sh" /usr/local/bin/codexswitch',
            '',
            '# Dependencies',
            'sudo apt-get install -y jq   # Debian/Ubuntu',
          ]} />
        </Scene>
      </Sequence>

      <Sequence from={seg(20)} durationInFrames={seg(12)}>
        <Scene title="API-key Profiles">
          <Code lines={[
            '# Add an OpenAI profile (interactive)',
            'codexswitch add',
            '',
            '# List & use',
            'codexswitch list',
            'codexswitch use my-openai',
            'eval "$(codexswitch env)"  # export env in current shell',
          ]} />
        </Scene>
      </Sequence>

      <Sequence from={seg(32)} durationInFrames={seg(14)}>
        <Scene title="OAuth Profiles (Codex login)">
          <div style={{display:'flex', gap:24, alignItems:'stretch'}}>
            <div style={{flex:1}}>
              <Terminal
                title="Terminal"
                lines={[
                  'codex login',
                  '# complete the browser flow…',
                  'codexswitch oauth-add personal',
                  '',
                  '# Login with another account',
                  'codex login',
                  'codexswitch oauth-add work',
                ]}
              />
            </div>
            <div style={{flex:1}}>
              <div style={{display:'grid', gap:16}}>
                <BrowserMock url="https://auth.example.com/oauth/authorize" page="login" />
                <BrowserMock url="https://auth.example.com/oauth/authorize" page="authorize" />
                <BrowserMock url="http://localhost:1455/callback" page="callback" />
                <BrowserMock url="http://localhost:1455/success" page="success" />
              </div>
            </div>
          </div>
        </Scene>
      </Sequence>

      <Sequence from={seg(46)} durationInFrames={seg(10)}>
        <Scene title="Switch & Run">
          <Code lines={[
            '# Switch OAuth session',
            'codexswitch oauth-use work',
            '',
            '# One-off run under a profile',
            'codexswitch oauth-codex personal -- chat',
          ]} />
        </Scene>
      </Sequence>

      <Sequence from={seg(56)} durationInFrames={seg(12)}>
        <Scene title="Router (Optional)" subtitle="Point Codex at your local router">
          <Code lines={[
            '# Example: run Codex with custom base URL',
            'codexswitch add  # set OPENAI_BASE_URL to http://127.0.0.1:4567',
            'codexswitch exec router -- codex chat --model gpt-4o-mini',
          ]} />
        </Scene>
      </Sequence>

      <Sequence from={seg(68)} durationInFrames={seg(12)}>
        <Scene title="Optional: Chatbot UI" subtitle="Clone and run the demo UI">
          <Code lines={[
            'git clone https://github.com/mckaywrigley/chatbot-ui',
            'cd chatbot-ui',
            'npm install',
            'npm run dev',
            '# Visit http://localhost:3000',
          ]} />
        </Scene>
      </Sequence>

      <Sequence from={seg(80)} durationInFrames={seg(10)}>
        <Scene title="Publish the Repo">
          <Code lines={[
            '# Create a new GitHub repo',
            'gh repo create codex_switcher --public --source=. --push',
            '',
            '# Repo URL',
            repoUrl,
          ]} />
        </Scene>
      </Sequence>
    </>
  );
};

export const WidescreenJarvis: React.FC<{repoUrl: string}> = ({repoUrl}) => {
  return <Flow repoUrl={repoUrl} />;
};

export const VerticalJarvis: React.FC<{repoUrl: string}> = ({repoUrl}) => {
  // Reuse the same flow; Remotion compositions set the aspect
  return <Flow repoUrl={repoUrl} />;
};
