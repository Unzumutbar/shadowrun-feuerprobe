module.exports = function addCheckBoxes(doc,page,host,prefix,expected) {
  const {PDFName,rgb}=require('pdf-lib');
  const annotations=page.node.Annots();
  const names=new Set();
  for(let i=(annotations?.size()||0)-1;i>=0;i--){
    const action=annotations.lookup(i).lookup(PDFName.of('A'));
    const uri=action?.lookup(PDFName.of('URI'))?.decodeText();
    if(!uri?.startsWith('https://'+host+'.invalid/'))continue;
    const name=uri.split('/').pop();
    const rect=annotations.lookup(i).lookup(PDFName.of('Rect')).asRectangle();
    annotations.remove(i);
    if(names.has(name))continue;
    names.add(name);
    const field=doc.getForm().createCheckBox(prefix+name);
    field.addToPage(page,{...rect,borderWidth:0.8,borderColor:rgb(0.1,0.2,0.25)});
  }
  if(names.size!==expected)throw Error('Missing checkbox fields: '+[...names]);
};
