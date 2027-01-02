// Second step of draw_map.sh: paints land, water and trees at 4 m per pixel into land.rgb.
// The ground colours are PREVIEW_COLOURS in modules/world/build/build_map.gd.
const fs=require('fs'),R=process.argv[2]+'/';const N=4096,M=4,H=8192;
const COL=["5f8a34","55592f","8a6b45","7d7f7c","d9b678","b3653f","5a4a35","eef3f7","4c4d50","8f8a80","a89a52","8b8c82"].map(s=>[0,2,4].map(i=>parseInt(s.substr(i,2),16)));
const ht=new Float32Array(N*N),rgb=new Float32Array(N*N*3);
const ab=f=>{const b=fs.readFileSync(R+f);return b.buffer.slice(b.byteOffset,b.byteOffset+b.length)};
for(let rz=-4;rz<4;rz++)for(let rx=-4;rx<4;rx++){const h=new Float32Array(ab(`height_${rx}_${rz}`)),c=new Uint32Array(ab(`control_${rx}_${rz}`)),t=new Uint8Array(ab(`tint_${rx}_${rz}`));
 for(let z=0;z<512;z++)for(let x=0;x<512;x++){let s=0,r=0,g=0,b=0;
  for(const o of [0,1,1024,1025]){const i=z*2*1024+x*2+o,v=c[i];s+=h[i];const A=COL[v>>>27&31]||COL[0],B=COL[v>>>22&31]||COL[0],k=(v>>>14&255)/255;r+=(A[0]+(B[0]-A[0])*k)*t[i*4]/255;g+=(A[1]+(B[1]-A[1])*k)*t[i*4+1]/255;b+=(A[2]+(B[2]-A[2])*k)*t[i*4+2]/255;}
  const p=((rz+4)*512+z)*N+(rx+4)*512+x;ht[p]=s/4;rgb[p*3]=r/4;rgb[p*3+1]=g/4;rgb[p*3+2]=b/4;}}
// Trees, 8 bytes each, as in map_scatter.gd.
const st=new Int32Array(ab('starts')),it=new DataView(ab('items'));const cnt={};
const T={1:[58,92,34],2:[92,122,48],3:[38,60,34],4:[176,192,200],5:[96,84,66],6:[84,108,48],7:[92,118,50],8:[88,112,62]};
for(let k=0;k<128*128;k++)for(let i=st[k];i<st[k+1];i++){const a=i*8,kd=it.getUint8(a+6);cnt[kd]=(cnt[kd]||0)+1;const c=T[kd];if(!c)continue;
 const x=((k%128)+it.getUint16(a,true)/65535)*128/M,z=(Math.floor(k/128)+it.getUint16(a+2,true)/65535)*128/M,r=kd==8?.5:it.getUint8(a+7)*3/256*(kd==4||kd==3?.75:1);
 for(let q=Math.floor(z-r);q<=z+r;q++)for(let w=Math.floor(x-r);w<=x+r;w++){if(q<0||w<0||q>=N||w>=N)continue;const d=Math.hypot(w+.5-x,q+.5-z);const al=Math.max(0,Math.min(1,r+.5-d))*.75;if(al<=0)continue;const p=(q*N+w)*3;const sh=1+.25*((x-w-.5)+(z-q-.5))/(r+.5);for(let j=0;j<3;j++)rgb[p+j]+=(c[j]*sh-rgb[p+j])*al;}}
// Water, and light from the north-west.
const L=[-.5,.75,-.43],l=Math.hypot(...L);let lo=1e9,hi=-1e9,hp=0;
const out=Buffer.alloc(N*N*3);const water=new Float32Array(N*N).fill(NaN);
const P=JSON.parse(fs.readFileSync(R+'map.json'));
for(const r of P.rivers){if(r.dry)continue;for(let i=0;i<r.points.length-1;i++){const A=r.points[i],B=r.points[i+1],wd=Math.max(r.widths[i],r.widths[i+1])+4;const dx=B[0]-A[0],dz=B[2]-A[2],q=Math.max(dx*dx+dz*dz,.001);
 for(let z=Math.floor((Math.min(A[2],B[2])-wd+H)/M);z<=(Math.max(A[2],B[2])+wd+H)/M;z++)for(let x=Math.floor((Math.min(A[0],B[0])-wd+H)/M);x<=(Math.max(A[0],B[0])+wd+H)/M;x++){if(x<0||z<0||x>=N||z>=N)continue;const X=x*M+2-H,Z=z*M+2-H;const u=Math.max(0,Math.min(1,((X-A[0])*dx+(Z-A[2])*dz)/q));const g=Math.hypot(X-A[0]-dx*u,Z-A[2]-dz*u);const w=r.widths[i]+(r.widths[i+1]-r.widths[i])*u;if(g<=w+1.5){const y=Math.max(0,A[1]+(B[1]-A[1])*u);const p=z*N+x;if(ht[p]<y+.3)water[p]=y+.4;}}}}
const sh=[74,150,178],dp=[22,62,92];
for(let z=0;z<N;z++)for(let x=0;x<N;x++){const p=z*N+x,h=ht[p];if(h<lo)lo=h;if(h>hi){hi=h;hp=p}
 const a=ht[z*N+Math.max(x-1,0)],b=ht[z*N+Math.min(x+1,N-1)],c=ht[Math.max(z-1,0)*N+x],d=ht[Math.min(z+1,N-1)*N+x];
 const nx=a-b,ny=4*M/2,nz=c-d,n=Math.hypot(nx,ny,nz);let f=.38+.86*Math.max(0,(nx*L[0]+ny*L[1]+nz*L[2])/(n*l));
 let s=h<0?0:water[p];for(let j=0;j<3;j++){let v;if(s===s&&h<s){const k=Math.min(1,(s-h)/28);v=sh[j]+(dp[j]-sh[j])*Math.sqrt(k);if(h<0&&h>-1)v=v*-h+ (1+h)*v}else v=rgb[p*3+j]*f*1.08;out[p*3+j]=Math.max(0,Math.min(255,v));}}
fs.writeFileSync(R+'land.rgb',out);
