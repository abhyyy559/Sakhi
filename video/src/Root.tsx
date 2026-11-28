import {Composition} from 'remotion';
import {SakhiLaunch, FPS, WIDTH, HEIGHT, DURATION_IN_FRAMES} from './SakhiFilm';

export const Root: React.FC = () => {
  return (
    <>
      <Composition
        id="SakhiLaunch"
        component={SakhiLaunch}
        durationInFrames={DURATION_IN_FRAMES}
        fps={FPS}
        width={WIDTH}
        height={HEIGHT}
        defaultProps={{}}
      />
    </>
  );
};
