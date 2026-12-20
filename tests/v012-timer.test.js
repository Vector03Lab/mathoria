import test from 'node:test';
import assert from 'node:assert/strict';
import {questionTime,initialGame,applyAnswer,lineKind} from '../js/arcade-012.js';
test('new timer: 10s initially, 1.5s question 70, 1s question 100 onwards',()=>{
 assert.equal(questionTime(0),10);
 assert.ok(Math.abs(questionTime(69)-1.5)<1e-9);
 assert.equal(questionTime(99),1);
 for(let i=0;i<99;i++)assert.ok(questionTime(i+1)<questionTime(i));
 for(let i=99;i<600;i++)assert.equal(questionTime(i),1);
});
test('current module retains bonuses, three lives, geometry',()=>{
 let s=initialGame();
 for(let i=0;i<10;i++)s=applyAnswer(s,true);
 assert.equal(s.score,40);assert.equal(s.maxStreak,10);
 s=applyAnswer(s,false);assert.equal(s.lives,2);assert.equal(s.streak,0);
 assert.equal(applyAnswer(applyAnswer(s,false),false).lives,0);
 assert.equal(lineKind([[20,30,90,30],[40,90,100,90]]),1);
 assert.equal(lineKind([[20,30,90,30],[130,70,130,150]]),2);
 assert.equal(lineKind([[20,30,90,30],[130,80,160,110]]),3);
 assert.equal(lineKind([[20,30,90,30],[130,30,210,30]]),4);
});
