// Stage is driven by correct answers (not round number or streak).
export const mailStage=correct=>Math.min(9,1+Math.floor(Math.max(0,correct)/10));
const cycleStages={2:5,3:6,7:7,8:8};
export function mailNeededStage(q){
 if(!q)return 1;
 const b=Number(q.base),n=Number(q.exponent);
 if(n===0)return 2;
 if(b>=10)return 9;
 if(n<=3)return 1;
 const digit=b%10;
 if([0,1,5,6].includes(digit))return 3;
 if([4,9].includes(digit))return 4;
 return cycleStages[digit]??1;
}
export function mailPendingLesson(correct,q,seen){
 const stage=mailStage(correct),needed=mailNeededStage(q);
 // A saved question from v0.16 is never replaced; teach its rule if required.
 const digit=needed===9?Number(q.base)%10:null;
 const prerequisite=digit===null?null:cycleStages[digit]??([0,1,5,6].includes(digit)?3:4);
 // On a new device or a legacy question, teach the prerequisite cycle BEFORE the multi-digit rule.
 return [...(stage<9?[stage]:[]),prerequisite,needed,stage].find(s=>s>=2&&!seen(s))??null;
}
export function mailTime(correct,q){
 const stage=mailStage(correct),needed=mailNeededStage(q),n=Number(q?.exponent??0);
 const slot=Math.max(0,correct)%10,progress=slot/9;
 const linear=(a,b)=>a+(b-a)*progress;
 // New techniques get a separate allowance, but familiar easy tasks do not slow the game.
 if(stage===1)return linear(15,11);
 if(stage===2)return linear(13,10);
 if(needed>=5&&needed<=8){
  const extra=n>=17?4:n>=11?2:0;
  if(stage===needed||needed>stage)return linear(18,13)+extra;
  return Math.max(7,12-Math.max(0,correct-80)/15)+extra;
 }
 if(needed===9){
  return (correct<90?linear(18,13):Math.max(8,13-(correct-90)/20))+(n>=17?4:n>=11?2:0);
 }
 if(needed===4&&stage===4)return linear(14,10);
 if(needed===3&&stage===3)return linear(12,9);
 return Math.max(6,11-Math.max(0,correct-20)/20);
}
const cycle=(b,digits)=>{
 const [a,c,d,e]=digits;
 return ['Цикл числа '+b,'Правило работает только для положительных целых показателей: 1, 2, 3 и далее. Раздели показатель на 4. Остатки 1, 2, 3 указывают первую, вторую, третью цифру цикла, остаток 0 — четвёртую. При показателе 0 результат равен 1.',
  String.raw`${b}^1\to${a}\qquad ${b}^4\to${e}`,
  String.raw`${a}\;\to\;${c}\;\to\;${d}\;\to\;${e}\;\to\;${a}\;\to\;\ldots`];
};
export const mailLessons={
 2:['Нулевая степень','Любое ненулевое число в нулевой степени равно 1. Не путай показатель 0 с основанием 0.',String.raw`5^0\to 1\qquad 8^0\to 1`],
 3:['Последняя цифра не меняется','Числа, оканчивающиеся на 0, 1, 5 и 6, при возведении в положительную целую степень сохраняют последнюю цифру. Нулевая степень ненулевого числа равна 1; 0⁰ в игре не встречается.',String.raw`5^7\to 5\qquad 6^9\to 6`],
 4:['Две цифры по очереди','У четвёрки последние цифры 4, 6, 4, 6… У девятки — 9, 1, 9, 1… Для положительных целых показателей: нечётный даёт первую цифру, чётный — вторую. Нулевая степень любого ненулевого числа равна 1.',String.raw`4^7\to 4\qquad 9^8\to 1`],
 5:cycle(2,[2,4,8,6]),
 6:cycle(3,[3,9,7,1]),
 7:cycle(7,[7,9,3,1]),
 8:cycle(8,[8,4,2,6]),
 9:['Смотри на последнюю цифру основания','Если показатель — положительное целое число, десятки и сотни не влияют на последнюю цифру степени. Используй знакомый цикл последней цифры основания. Нулевую степень рассматривай отдельно.',String.raw`23^5\to 3\qquad 48^6\to 4`]
};
