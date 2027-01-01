using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
class Child {
 [DllImport("user32.dll",CharSet=CharSet.Unicode)]static extern IntPtr CreateWindowEx(int ex,string cls,string title,int flags,int x,int y,int w,int h,IntPtr parent,IntPtr menu,IntPtr inst,IntPtr param);
 [DllImport("user32.dll")]static extern IntPtr GetParent(IntPtr h);
 [DllImport("user32.dll")]static extern bool GetClientRect(IntPtr h,out Rect r);
 [DllImport("user32.dll",EntryPoint="GetWindowLongW")]static extern int Style(IntPtr h,int i);
 [StructLayout(LayoutKind.Sequential)]struct Rect{public int x,y,w,h;}
 [StructLayout(LayoutKind.Sequential)]struct Msg{public IntPtr win;public int id;public IntPtr wp,lp;public uint time;public int x,y,pad;}
 [DllImport("user32.dll",EntryPoint="PeekMessageW")]static extern bool PeekMessage(out Msg m,IntPtr win,int a,int b,int remove);
 [DllImport("user32.dll",EntryPoint="DispatchMessageW")]static extern IntPtr DispatchMessage(ref Msg m);
 static int Main(string[] args){
 if(args.Length<2||args[1]!="/Game/FPSProject/Level/Chapter1/PL_Chapter1"||!File.ReadAllText("LastResort/Config/UserEngine.ini").Contains(args[1]))return 1;
 IntPtr zero=IntPtr.Zero,h=CreateWindowEx(0,"STATIC","QA mission",0x10CF0000,20,20,420,300,zero,zero,zero,zero);
 if(h==zero)return 2;
 DateTime end=DateTime.UtcNow.AddSeconds(15);
 int stable=0;
 while(DateTime.UtcNow<end){
 Msg msg;while(PeekMessage(out msg,zero,0,0,1))DispatchMessage(ref msg);
 var p=GetParent(h);
 Rect a,b;
 if(p!=zero && (Style(h,-16)&0x40000000)!=0 && GetClientRect(h,out a)&&GetClientRect(p,out b)&&a.w==b.w&&a.h==b.h&&a.w>400&&++stable>35){
 Directory.CreateDirectory("LastResort/Saved");File.AppendAllText("LastResort/Saved/result.txt","ok");return 0;
 }
 Thread.Sleep(20);
 }
 return 3;
 }
}
