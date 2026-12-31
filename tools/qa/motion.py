"""Compare the smoothness of films from tools/art/film.sh. Needs OpenCV.
python3 tools/qa/motion.py before.mp4 after.mp4
Read it as before against after on the same drive, never as a pass mark. It is
fixed-step film, so it says nothing about frame rate on a phone."""
import cv2,numpy as np,sys
# Camera/whole-picture motion per frame, how suddenly it changes, and flicker left after lining frames up.
def run(p):
    c=cv2.VideoCapture(p);F=[]
    while True:
        ok,f=c.read()
        if not ok:break
        F.append(cv2.cvtColor(f,cv2.COLOR_BGR2GRAY).astype(np.float32))
    mot=[];fl=[]
    for a,b in zip(F,F[1:]):
        A=a[100:330,100:460];B=b[100:330,100:460]
        flow=cv2.calcOpticalFlowFarneback(a.astype(np.uint8),b.astype(np.uint8),None,.5,3,21,3,5,1.1,0)
        h,w=a.shape;y,x=np.mgrid[0:h,0:w].astype(np.float32)
        back=cv2.remap(b,x+flow[...,0],y+flow[...,1],cv2.INTER_LINEAR)
        d=np.abs(back-a);d[:75]=0;d[250:,470:]=0;d[230:,:100]=0
        fl.append(d.mean());mot.append(np.median(flow[180:330,110:460].reshape(-1,2),0))
    mot=np.array(mot);jerk=np.linalg.norm(np.diff(mot,axis=0),axis=1)
    return F,np.array(fl),mot,jerk
for n in sys.argv[1:]:
    F,fl,m,j=run(n)
    print(n,len(F),'frames; flicker mean %.2f p95 %.2f'%(fl.mean(),np.percentile(fl,95)),'worst frames',np.argsort(fl)[-5:][::-1],fl[np.argsort(fl)[-5:][::-1]].round(2),'| jerk p95 %.2f max %.2f at'%(np.percentile(j,95),j.max()),np.argsort(j)[-4:][::-1])
