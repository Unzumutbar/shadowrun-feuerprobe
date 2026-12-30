// The head of the runner without a sheet. Hood, mask and visor belong to the jacket,
// so whoever puts on a costume shows a face for once.
const {hex}=require("../entwurf/shape.cjs"),{face,hair,headPieces,bones,LEGS,limbs}=require("./wear.cjs");
function nobody(){
	const f=face({skin:hex("a97f66"),eye:hex("5f4a36"),browcol:hex("221a1a"),extra:parts=>parts.push(hair(f,{front:0.062,side:0.004,back:-0.056,peak:0.005,rise:[0.0040,0.0125],comb:[210,80,60],rough:1.2,dark:hex("1c1719"),light:hex("5b473c")}))});
	return {name:"nobody",budget:4000,joints:bones(f,LEGS(1.05,{leather:hex("15161d")}),limbs(0.196,[0.066,0.056,0.044],{col:hex("39455f"),skin:hex("22252f"),cuff:hex("171a24")}),{number:[0,1.275,0.15]}),pieces:()=>headPieces(f,3600)}}
module.exports={nobody};
