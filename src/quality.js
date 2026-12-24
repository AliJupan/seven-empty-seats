// Keeps the game smooth on slow computers: when pictures take too long, they
// are drawn with fewer dots, and with more again once there is time.
const STEPS = [1, 0.85, 0.7, 0.55, 0.45];
const SLOW = 1 / 42; // seconds for each picture
const EASY = 1 / 57;
const PATIENCE = 1.5; // seconds of slow pictures before anything changes
const AGAIN = 12; // and of quick ones before it tries for more
const PAUSE = 0.25; // longer than this, the page was hidden or something loaded

export function createQuality() {
  let step = 0;
  let average = 1 / 60;
  let slow = 0;
  let easy = 0;
  let worst = -1; // the last step that turned out to be too much
  let before = 0; // seconds for each picture when it first got slow
  let useless = false; // fewer dots don't help: the screen itself is slow

  function change(to) {
    step = to;
    slow = 0;
    easy = 0;
  }

  return {
    scale: () => STEPS[step],
    watch(elapsed) {
      if (elapsed > PAUSE || useless) return;
      average += (elapsed - average) * 0.06;
      slow = average > SLOW ? slow + elapsed : 0;
      easy = average < EASY ? easy + elapsed : 0;
      if (slow > PATIENCE) {
        if (step === 0) before = average;
        if (step < STEPS.length - 1) {
          worst = step;
          change(step + 1);
        } else if (average > before * 0.92) {
          useless = true;
          change(0);
        }
      } else if (easy > AGAIN && step > worst + 1) change(step - 1);
    },
  };
}
