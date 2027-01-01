using System.IO;
using System.Threading;
class Child {
 static int Main(){
 if(!File.Exists("LastResort/Binaries/Win64/FPSProject-Win64-Shipping.exe"))return 1;
 Directory.CreateDirectory("LastResort/Saved");
 File.AppendAllText("LastResort/Saved/result.txt","ok");
 Thread.Sleep(3500);return 0;
 }
}
