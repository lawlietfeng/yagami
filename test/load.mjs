import fs from 'node:fs';
const file = name=>fs.readFileSync(new URL('../src/'+name,import.meta.url),'utf8');
export const ROOMS=JSON.parse(file('rooms.json'));
export const {Game,freshSave,validatedSave,bestiary} = new Function('ROOMS',file('game.js')+'\nreturn {Game,freshSave,validatedSave,bestiary}')(ROOMS);
export function run(game,frames,key={}){
  for(let i=0;i<frames;i++)game.step(typeof key==='function'?key(i,game):key);
  return game;
}
