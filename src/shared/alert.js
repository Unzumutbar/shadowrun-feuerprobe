// Highest threshold reached this run, even after Alert drops.
const alertLimits = [[2,1],[4,3],[6,6]];
function alertFloor(peak){
  return alertLimits.reduce((min,[level,floor])=>peak>=level?floor:min,0);
}
function currentFloor(state){
  return state.limitsEnabled===false?0:alertFloor(state.peak);
}
function changeAlert(state,value){
  state.peak=Math.max(state.peak||0,state.alert,Math.min(6,value));
  state.alert=Math.max(currentFloor(state),Math.min(6,value));
}
const alertRule={
 de:'Pro Vorfall einmal: Erfolg −1, kritischer Erfolg −2. Alternativ einen drohenden Anstieg verhindern.<br><b>Alarmschwellen (optional):</b> Ab 2 bleibt Alert mindestens bei 1, ab 4 mindestens bei 3. Bei 6 bleibt der Lockdown bis zum Ende des Runs bestehen.',
 en:'Once per incident: success −1, critical success −2. Alternatively, prevent an imminent increase.<br><b>Alert thresholds (optional):</b> Once Alert reaches 2, it cannot drop below 1. At 4 the minimum becomes 3. At 6, lockdown lasts for the rest of the run.'
};
