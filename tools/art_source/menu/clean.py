import cv2,numpy as np,torch,onnxruntime as ort
im=cv2.imread('ref.png'); H,W=im.shape[:2]
def seg(img):
    s=ort.InferenceSession('isnet-general-use.onnx',providers=['CPUExecutionProvider']); x=cv2.resize(img[...,::-1],(1024,1024)).astype(np.float32)/255-.5; o=s.run(None,{s.get_inputs()[0].name:x.transpose(2,0,1)[None]})[0][0,0]; o=(o-o.min())/(o.max()-o.min()); return cv2.resize(o,(img.shape[1],img.shape[0]))
x0,y0,x1,y1=1080,130,1560,940; a=np.zeros((H,W),np.float32); a[y0:y1,x0:x1]=seg(im[y0:y1,x0:x1]); cv2.imwrite('ram_raw.png',(a*255).astype(np.uint8))
m=np.zeros((H,W),np.uint8); R=lambda *b:cv2.rectangle(m,b[:2],b[2:],255,-1)
R(70,50,612,325); R(66,362,474,874); cv2.circle(m,(1572,60),42,255,-1); R(1440,850,1616,950)
for b in((820,106,864,134),(758,150,796,172),(872,138,906,156),(928,192,970,216),(874,216,900,232),(770,254,794,270)): R(*b)
R(812,586,962,712)
cv2.imwrite('mask_ui.png',m)
L=torch.jit.load('big-lama.pt',map_location='cpu').eval()
def lama(img,mask):
    h,w=img.shape[:2]; ph,pw=(8-h%8)%8,(8-w%8)%8; i=cv2.copyMakeBorder(img,0,ph,0,pw,cv2.BORDER_REFLECT)[...,::-1].astype(np.float32)/255; k=cv2.copyMakeBorder(mask,0,ph,0,pw,cv2.BORDER_REFLECT)>0
    with torch.no_grad(): o=L(torch.from_numpy(i.copy()).permute(2,0,1)[None],torch.from_numpy(k.astype(np.float32))[None,None])[0].permute(1,2,0).numpy()
    return (np.clip(o,0,1)*255).astype(np.uint8)[:h,:w,::-1].copy()
p1=lama(im,m); cv2.imwrite('p1.png',p1)
r=cv2.dilate((a>.08).astype(np.uint8)*255,np.ones((17,17),np.uint8)); r[840:930,1100:1400]|=cv2.dilate((a>.05).astype(np.uint8)*255,np.ones((9,41),np.uint8))[840:930,1100:1400]
p2=lama(p1,r); cv2.imwrite('p2.png',p2)
c=im.astype(np.float32)*a[...,None]+np.array([60,200,60])*(1-a[...,None]); cv2.imwrite('view.jpg',np.vstack([np.hstack([p1,p2]),np.hstack([c.astype(np.uint8),im])])[::1,::1])
