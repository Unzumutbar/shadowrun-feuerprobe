// The head of the runner without a sheet. Hood, mask and visor belong to the jacket,
// so whoever puts on a costume shows a face for once.
const {hex}=require("../entwurf/shape.cjs"),{bones,LEGS,limbs}=require("./wear.cjs"),{skull,short}=require("./heads.cjs");
function nobody(){
	const f=skull({key:"nobody",skin:"a97f66",soft:0.18,jaw:0.0090,long:0.0100,chin:0.0265,neck:0.0510,hair:c=>short(c,[["221b1c","5b473c"],["1c1719","463630"]])}),pieces=f.pieces();
	return {name:"nobody",trace:true,budget:pieces.reduce((a,q)=>a+q.tris,0)+10,joints:bones(f,LEGS(1.05,{leather:hex("15161d")}),limbs(0.196,[0.066,0.056,0.044],{col:hex("39455f"),skin:hex("22252f"),cuff:hex("171a24")}),{number:[0,1.275,0.15]}),pieces:()=>pieces}}
module.exports={nobody};
