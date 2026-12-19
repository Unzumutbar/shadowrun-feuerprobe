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
 de:'Pro Vorfall einmal: Erfolg −1, kritischer Erfolg −2. Alternativ einen drohenden Anstieg verhindern. Ab der höchsten erreichten Schwelle gilt für den Rest des Runs ein Mindestwert: ab 2 mindestens 1, ab 4 mindestens 3. Bei 6 bleibt der Lockdown bestehen.',
 en:'Once per incident: success −1, critical success −2. Alternatively, prevent an imminent increase. The highest threshold reached sets the minimum for the rest of the run: reach 2 and keep at least 1, reach 4 and keep at least 3. At 6, lockdown is permanent.'
};
