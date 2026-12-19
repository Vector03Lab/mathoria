import test from 'node:test';
import assert from 'node:assert/strict';
import {homeProgress,dailyLabel,routeNames} from '../js/home.js';
import {petGrowth} from '../js/pet-room.js';
test('dashboard stage 4 means three completed leagues, not four',()=>{
 assert.deepEqual(homeProgress(4),{stage:4,completed:3,percent:37.5,rank:'Бронза'});
 assert.equal(homeProgress(1).completed,0);assert.equal(homeProgress(9).percent,100);assert.equal(homeProgress(9).rank,'Все лиги пройдены');
 assert.equal(Object.keys(routeNames).length,3);
});
test('daily card distinguishes not started, in progress, finished',()=>{
 assert.equal(dailyLabel({state:'not_started'}),'5 заданий ждут тебя');
 assert.equal(dailyLabel({state:'in_progress',count:2}),'Пройдено 2 из 5');
 assert.equal(dailyLabel({state:'finished',score:5}),'Сегодня выполнено');
});
test('pet grows every 42 calendar days and never disappears at adulthood',()=>{
 assert.equal(petGrowth(0).label,'Малыш');assert.equal(petGrowth(41).next,1);
 for(let i=1;i<=4;i++){assert.equal(petGrowth(i*42).level,i);assert.equal(petGrowth(i*42-1).level,i-1);}
 assert.equal(petGrowth(168).next,null);assert.equal(petGrowth(365).scale,1.6);assert.equal(petGrowth(-5).level,0);
});
