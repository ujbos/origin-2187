let b=Buffer.alloc(24*4*28*4*4),colors='0a1023 182b41 345270 7999ad 2a1b31 5c3041 a75238 f6ab70 ffdb99 d43c20 ff8127 ffe692 75ffe7 ffffff 158ea2'.split(' ')
for(let row=0;row<4;row++)for(let col=0;col<4;col++){
let direction=[0,1,0,-1][col], side=row===1||row===3, back=row===2
function r(x,y,w,h,c){for(let i=x;i<x+w;i++)for(let j=y;j<y+h;j++){
let pos=4*((row*28+j)*96+col*24+(row===3?23-i:i))
b.writeUInt32BE(parseInt(colors[c]+'ff',16),pos)}}
let bob=Math.abs(direction)
for(let i of [-1,1]){
let l=side?10+direction*3*i:10+i*3,h=side?0:direction*i
r(l-1,19+h,6,7,0);r(l,20+h,4,3,2);r(l,21+h,4,1,3);r(l,24+h,4,1,1);r(l+(side?3:0),24+h,2,1,9)}
r(5,13-bob,14,8,0);r(7,14-bob,10,6,9);r(8,15-bob,8,4,10)
r(9,14-bob,6,7,1);r(8,19-bob,8,1,3);r(9,19-bob,2,2,7)
for(let i of [-1,1]){let x=side?10-i*direction*3:10+i*6,y=14-bob+i*direction;r(x-1,y,5,7,0);r(x,y,3,4,9);r(x,y,3,2,10);r(x,y+5,3,1,3)}
r(6,12-bob,12,3,0);r(6,12-bob,12,2,9);r(10,13-bob,7,1,11)
if(back||side){let x=side?4:8;r(x,14-bob,side?4:8,7,0);r(x+1,15-bob,side?2:6,5,2);r(x+1,16-bob,side?2:5,1,12)}
r(5,4-bob,14,8,0);r(7,2-bob,10,11,0);r(6,3-bob,12,8,4);r(7,2-bob,7,1,5);r(8,3-bob,9,2,5);r(5,4-bob,5,1,6);r(8,1-bob,4,2,0);r(12,4-bob,4,1,6)
if(!back){let x=side?12:7;r(x,7-bob,10-(side?3:0),5,7);r(x,7-bob,side?7:10,3,1);r(x+1,8-bob,side?6:8,1,12);r(x+2,8-bob,2,1,13);r(x+3,11-bob,3,1,8)}
let ear=side?8:4;r(ear,6-bob,4,6,0);r(ear+1,7-bob,2,4,10);r(ear+1,8-bob,2,1,11)
// Ceramic helmet, illuminated ear radio, shoulder plates and mechanic harness.
r(6,4-bob,12,2,2);r(8,2-bob,8,2,3);r(7,3-bob,10,1,11)
r(10,2-bob,3,4,9);r(11,2-bob,1,4,10)
r(ear,5-bob,1,5,3);r(ear,3-bob,1,2,12)
if(!back){r(side?12:7,6-bob,side?7:10,1,3);r(side?16:14,8-bob,1,2,13)}
else{r(8,8-bob,8,2,1);r(10,8-bob,4,1,12)}
r(7,12-bob,10,2,9);r(8,12-bob,6,1,10)
r(5,13-bob,4,2,3);r(15,13-bob,4,2,3)
r(9,18-bob,6,2,0);r(11,18-bob,2,1,11)
r(9,15-bob,4,1,12);r(14,17-bob,2,3,6)
if(side){r(2,13-bob,6,2,9);r(1,14-bob+direction,3,1,10)}
}
process.stdout.write(b)
