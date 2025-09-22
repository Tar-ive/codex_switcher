import { Composition } from 'remotion';
import { WidescreenJarvis, VerticalJarvis } from './JarvisShowcase';

export const RemotionRoot: React.FC = () => {
  return (
    <>
      <Composition
        id="WidescreenJarvis"
        component={WidescreenJarvis}
        width={1920}
        height={1080}
        fps={30}
        durationInFrames={30 * 90}
        defaultProps={{
          repoUrl: process.env.CODEX_SWITCHER_REPO_URL || 'https://github.com/yourname/codex_switcher',
        }}
      />
      <Composition
        id="VerticalJarvis"
        component={VerticalJarvis}
        width={1080}
        height={1920}
        fps={30}
        durationInFrames={30 * 90}
        defaultProps={{
          repoUrl: process.env.CODEX_SWITCHER_REPO_URL || 'https://github.com/yourname/codex_switcher',
        }}
      />
    </>
  );
};

export default RemotionRoot;

