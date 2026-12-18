export function walkToSign() {
  const inputs = ['pause 120'];
  // The rebuilt village has cottages along its north lane. Follow the open
  // path around them to the south gate instead of the old straight column.
  inputs.push('goto 3 4');
  for (let x = 4; x <= 15; x++) inputs.push(`goto ${x} 4`);
  for (let y = 5; y <= 28; y++) inputs.push(`goto 15 ${y}`);
  inputs.push('press 30 down', 'warp 0', 'pause 200');
  inputs.push('put 14 23');
  return inputs;
}
