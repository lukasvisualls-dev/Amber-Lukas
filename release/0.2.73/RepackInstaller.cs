using System;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using Mono.Cecil;
using Mono.Cecil.Cil;

class RepackInstaller
{
    static string Hash(Stream input) {
        using(var h=SHA256.Create()) return BitConverter.ToString(h.ComputeHash(input)).Replace("-","").ToLowerInvariant();
    }

    static void Main(string[] args)
    {
        using(var module=ModuleDefinition.ReadModule(args[0]))
        using(var payload=File.OpenRead(args[1]))
        {
            var resource=module.Resources.OfType<EmbeddedResource>().Single(r=>r.Name=="game.zip");
            string oldHash;
            using(var previous=resource.GetResourceStream()) oldHash=Hash(previous);
            string newHash=Hash(payload); payload.Position=0;
            module.Resources[module.Resources.IndexOf(resource)]=new EmbeddedResource("game.zip",resource.Attributes,payload);
            int hashEdits=0,versionEdits=0;
            Func<string,string> rep=s=>{
                if(s.Contains(oldHash)) hashEdits++;
                if(s.Contains("0.2.63")) versionEdits++;
                return s.Replace(oldHash,newHash).Replace("0.2.63","0.2.73");
            };
            foreach(var t in module.GetTypes()){
                foreach(var f in t.Fields) if(f.HasConstant && f.Constant is string) f.Constant=rep((string)f.Constant);
                foreach(var m in t.Methods.Where(x=>x.HasBody))
                foreach(var i in m.Body.Instructions.Where(x=>x.OpCode==OpCodes.Ldstr)) i.Operand=rep((string)i.Operand);
            }
            if(hashEdits<1||versionEdits<1) throw new InvalidDataException("Installer markers");
            module.Name=rep(module.Name);module.Assembly.Name.Name=rep(module.Assembly.Name.Name);
            module.Assembly.Name.Version=new Version(0,2,73,0);
            foreach(var att in module.Assembly.CustomAttributes)
                if(att.AttributeType.Name=="AssemblyFileVersionAttribute"||att.AttributeType.Name=="AssemblyInformationalVersionAttribute")
                    att.ConstructorArguments[0]=new CustomAttributeArgument(module.TypeSystem.String,"0.2.73.0");
            module.Write(args[2]);
            Console.WriteLine("INSTALLER_PAYLOAD_SHA256 "+newHash+" markers="+hashEdits+","+versionEdits);
        }
    }
}
