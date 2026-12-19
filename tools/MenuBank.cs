using System;
using System.IO;
using System.Text;
public static class MenuBank {
 static int I(byte[] b,int i){return BitConverter.ToInt32(b,i);}
 static string Tag(byte[] b,int i){return Encoding.ASCII.GetString(b,i,4);}
 static void Set(byte[] b,int i,int v){Buffer.BlockCopy(BitConverter.GetBytes(v),0,b,i,4);}
 static byte[] ConvertWave(byte[] b,bool eight){
  if(b.Length<44||Tag(b,0)!="RIFF"||Tag(b,8)!="WAVE")throw new Exception("Select a PCM WAV file.");
  int rate=0,ch=0,start=0,len=0;
  for(int p=12;p+8<=b.Length;){
   int n=I(b,p+4);
   if(n<0||n>b.Length-p-8)throw new Exception("Invalid WAV chunk.");
   if(Tag(b,p)=="fmt " && n>=16 && BitConverter.ToInt16(b,p+8)==1 && BitConverter.ToInt16(b,p+22)==16){
    ch=BitConverter.ToInt16(b,p+10);rate=I(b,p+12);
   }
   if(Tag(b,p)=="data"){start=p+8;len=n;break;}
   p+=8+n+(n&1);
  }
  if(ch<1||ch>2||rate<11025||rate>192000||len<ch*2)throw new Exception("Use 16-bit PCM WAV, mono or stereo, 11025-192000 Hz.");
  int frames=len/(2*ch), count=(int)((long)frames*11025/rate);
  if(count<1||count>11025*600)throw new Exception("Choose a track up to 10 minutes long.");
  int size=count*(eight?1:2);
  byte[] a=new byte[44+size+(size&1)];
  using(var w=new BinaryWriter(new MemoryStream(a))){
   w.Write(Encoding.ASCII.GetBytes("RIFF"));w.Write(a.Length-8);w.Write(Encoding.ASCII.GetBytes("WAVEfmt "));
   w.Write(16);w.Write((short)1);w.Write((short)1);w.Write(11025);w.Write(11025*(eight?1:2));w.Write((short)(eight?1:2));w.Write((short)(eight?8:16));
   w.Write(Encoding.ASCII.GetBytes("data"));w.Write(size);
   for(int i=0;i<count;i++){
    int left=(int)((long)i*rate/11025), right=(int)((long)(i+1)*rate/11025);
    long sum=0;
    for(int j=left*ch;j<right*ch;j++)sum+=BitConverter.ToInt16(b,start+2*j);
    double sample=.35*sum/((right-left)*ch);
    if(eight)w.Write((byte)Math.Round(128+sample/256));else w.Write((short)Math.Round(sample));
   }
  }
  return a;
 }
 public static byte[] Build(byte[] src,byte[] audio,int target,bool quietEffects){
  if(src.Length!=922478||Tag(src,0)!="BOTG"||I(src,4)!=921866||I(src,8)!=17)throw new Exception("Unexpected bank.");
  int table=I(src,4);byte[] index=new byte[612];Buffer.BlockCopy(src,table,index,0,612);
  using(var output=new MemoryStream()){
   output.Write(src,0,12);
   for(int i=0;i<17;i++){
    int off=I(index,36*i+28),len=I(index,36*i+32);
    byte[] entry=new byte[len];Buffer.BlockCopy(src,off,entry,0,len);
    if(i==target && audio!=null)entry=ConvertWave(audio,i==1);
    else if(i<2 || (quietEffects && i>=3)){
     int p=12;
     while(p+8<=len && Tag(entry,p)!="data"){int n=I(entry,p+4);p+=8+n+(n&1);}
     if(p+8>len||Tag(entry,p)!="data")throw new Exception("Unexpected menu sound format.");
     int end=p+8+I(entry,p+4);byte silence=(byte)(entry[34]==8?128:0);
     for(int j=p+8;j<end;j++)entry[j]=silence;
    }
    Set(index,36*i+28,(int)output.Position);Set(index,36*i+32,entry.Length);output.Write(entry,0,entry.Length);
   }
   int pos=(int)output.Position;output.Write(index,0,index.Length);byte[] result=output.ToArray();Set(result,4,pos);return result;
  }
 }
}
