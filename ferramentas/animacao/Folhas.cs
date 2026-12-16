using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.IO;
using System.Globalization;

// Empacota desenhos completos, sem criar poses ou interpolar partes do personagem.
class Folhas {
    const string pasta="ferramentas/animacao/";
    const int W=384,H=320,solo=294;
    static string[] vistas={"frente","diagonal","lateral","costas_diagonal","costas"};
    static string[] nomes={"caminhada","repouso","chifre","golpe","investida","casco","impacto","corrida","esquiva","varrida","estocada"};
    static int[] qtd={24,32,24,16,16,16,16,16,16,16,16};
    static double[] duracao={1.4,2,1.4,.5,.5,.24,1.7,.8,.36,.5,.5};
    static StringBuilder ext=new StringBuilder("[gd_resource type=\"SpriteFrames\" format=3]\n");
    static StringBuilder sub=new StringBuilder(),anim=new StringBuilder();
    class Figura {
        public int id,area;
        public Rectangle r;
        public int X {get{return r.Left+r.Width/2;}}
        public int Y {get{return r.Top+r.Height/2;}}
    }
    // Segmenta pela transparência, removendo a névoa branca residual de algumas folhas.
    static List<Figura> Separar(Bitmap b,out int[] rotulo,out int[] pixels){
        int w=b.Width,h=b.Height;
        pixels=new int[w*h]; rotulo=new int[w*h];
        var info=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
        Marshal.Copy(info.Scan0,pixels,0,w*h); b.UnlockBits(info);
        int[] fila=new int[w*h];
        // Algumas folhas têm fundo branco quase opaco, outras têm névoa rosada.
        int claros=0,nevoa=0;
        foreach(int p in pixels){
            int a=(int)((uint)p>>24);
            if(a>=100 && (p>>8&255)>205)claros++;
            if(a>40 && a<160)nevoa++;
        }
        bool branco=claros>w*h/12, fosco=nevoa>w*h/12;
        for(int i=0;i<pixels.Length;i++){
            int p=pixels[i],a=(int)((uint)p>>24),r=p>>16&255,g=p>>8&255,z=p&255;
            int cromatismo=Math.Max(r,Math.Max(g,z))-Math.Min(r,Math.Min(g,z));
            if(a<(fosco?178:100) || ((branco||fosco) && g>140 && cromatismo<40))rotulo[i]=-1;
        }
        if(branco||fosco){
            // Distinguir um brilho dentro do chifre de um vão entre as patas.
            for(int i=2*w+2;i<w*h-2*w-2;i++){
                if(rotulo[i]==0 || (uint)pixels[i]>>24<200)continue;
                int vizinhos=0;
                for(int y=-2;y<=2;y++)for(int x=-2;x<=2;x++){
                    int q=i+y*w+x,c=pixels[q];
                    if(rotulo[q]==0 && (c>>16&255)>200 && (c>>8&255)>104)vizinhos++;
                }
                if(vizinhos>=8 || (vizinhos>=3 && (pixels[i]>>16&255)>225 && (pixels[i]&255)>190))rotulo[i]=-3;
            }
            for(int i=0;i<w*h;i++)if(rotulo[i]==-3)rotulo[i]=0;
        }
        int id=0;
        List<Figura> lista=new List<Figura>();
        foreach(int inicio in Enumerable.Range(0,w*h)){
            if(rotulo[inicio]!=0)continue;
            int n=1,esq=w,dir=0,cima=h,baixo=0;
            fila[0]=inicio;rotulo[inicio]=++id;
            for(int k=0;k<n;k++){
                int p=fila[k],x=p%w,y=p/w;
                esq=Math.Min(esq,x);dir=Math.Max(dir,x);cima=Math.Min(cima,y);baixo=Math.Max(baixo,y);
                for(int j=Math.Max(0,y-1);j<=Math.Min(h-1,y+1);j++)
                    for(int i=Math.Max(0,x-1);i<=Math.Min(w-1,x+1);i++){
                        int ix=j*w+i;if(rotulo[ix]!=0)continue;
                        rotulo[ix]=id;fila[n++]=ix;
                    }
            }
            if(n>w*h/750)lista.Add(new Figura{id=id,r=Rectangle.FromLTRB(esq,cima,dir+1,baixo+1),area=n});
        }
        return lista;
    }
    // O fundo claro das duas folhas verticais contaminou inclusive pixels opacos.
    // Recuperar o contorno violeta por dentro da silhueta, sem diminuir a máscara.
    static void LimparContorno(int[] data,int w,int h){
        int[] original=(int[])data.Clone();
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x,p=original[i];
            if((uint)p>>24==0)continue;
            int fundo=0;
            for(int dy=-4;dy<=4;dy++)for(int dx=-4;dx<=4;dx++){
                int xx=x+dx,yy=y+dy;
                if(xx<0||xx>=w||yy<0||yy>=h||(uint)original[yy*w+xx]>>24<96)
                    fundo+=(5-Math.Abs(dx))*(5-Math.Abs(dy));
            }
            if(fundo==0)continue;
            double t=Math.Min(.96,fundo/225.0);
            int r=p>>16&255,g=p>>8&255,b=p&255;
            if(g>169 && b>145){
                g=Math.Min(g,170);
                b=Math.Min(b,y<h/4?134:190);
            }
            r-=(int)(t*Math.Max(0,r-48));
            g-=(int)(t*Math.Max(0,g-16));
            b-=(int)(t*Math.Max(0,b-49));
            data[i]=(p & unchecked((int)0xff000000)) | r<<16 | g<<8 | b;
        }
    }
    // Amostras da quitina no repouso frontal em intervalos de 20 de luminosidade.
    // A mesma curva para todos os quadros evita oscilações de cor durante o gesto.
    static readonly int[,] violeta={
        {0,0,0},{32,12,32},{56,24,63},{80,34,99},{105,45,137},
        {135,56,156},{170,73,170},{192,94,188},{212,115,208},{232,136,224}
    };
    static double Rampa(double t){
        t=Math.Max(0,Math.Min(1,t));
        return t*t*(3-2*t);
    }
    static void Harmonizar(int[] data){
        for(int i=0;i<data.Length;i++){
            int p=data[i],r=p>>16&255,g=p>>8&255,b=p&255;
            if(p==0 || b<=g || r-b>=55)continue;
            double luz=.28*r+.53*g+.19*b;
            if(luz>=180)continue;
            // Atenuar a correção ao chegar aos reflexos claros, vermelhos e dourados.
            double peso=.88*Rampa((b-g)/16.0)*Rampa((55+b-r)/35.0)*Rampa((180-luz)/53);
            int k=(int)(luz/20);
            double f=luz/20-k;
            int resultado=p & unchecked((int)0xff000000);
            for(int c=0;c<3;c++){
                int shift=16-8*c;
                int atual=p>>shift&255;
                double alvo=violeta[k,c]*(1-f)+violeta[k+1,c]*f;
                resultado|=(int)Math.Round(atual+peso*(alvo-atual))<<shift;
            }
            data[i]=resultado;
        }
    }
    static Bitmap Isolar(Figura f,int w,int[] rotulo,int[] pixels,bool limpar){
        int largura=f.r.Width,altura=f.r.Height;
        Bitmap b=new Bitmap(largura,altura,PixelFormat.Format32bppArgb);
        int[] data=new int[largura*altura];
        for(int j=0;j<altura;j++)for(int i=0;i<largura;i++){
            int p=(j+f.r.Top)*w+f.r.Left+i;
            bool interior=i>0 && i<largura-1 && j>0 && j<altura-1;
            bool cercado=interior && rotulo[p-w]==f.id && rotulo[p+w]==f.id && rotulo[p+1]==f.id && rotulo[p-1]==f.id;
            if(cercado && (rotulo[p]==f.id || (pixels[p]>>8&255)<135))data[j*largura+i]=pixels[p] | unchecked((int)0xff000000);
            else if(rotulo[p]==f.id){
                int cor=pixels[p],g=cor>>8&255;
                // Retirar a contribuição do fundo claro nos pixels de cobertura parcial.
                if(g>35 && p>2*w+2 && p<rotulo.Length-2*w-2){
                    int menor=g;
                    for(int y=-2;y<=2;y++)for(int x=-2;x<=2;x++){
                        int q=p+y*w+x;
                        if(rotulo[q]==f.id)menor=Math.Min(menor,pixels[q]>>8&255);
                    }
                    int excesso=Math.Max(0,g-menor-12);
                    if(excesso>0){
                        int alpha=(int)((uint)cor>>24);
                        cor=(alpha-Math.Min(alpha/2,excesso))<<24 | Math.Max(0,(cor>>16&255)-excesso)<<16
                            | (g-excesso)<<8 | Math.Max(0,(cor&255)-excesso);
                    }
                }
                data[j*largura+i]=cor;
            }
        }
        if(limpar)LimparContorno(data,largura,altura);
        Harmonizar(data);
        var info=b.LockBits(new Rectangle(0,0,largura,altura),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);
        Marshal.Copy(data,0,info.Scan0,data.Length);b.UnlockBits(info);
        return b;
    }
    // Uma única correção de luz para toda a folha. O repouso da mesma direção
    // fornece as sombras, meios-tons e reflexos da quitina, sem afetar o lenço.
    static int[] Ler(Bitmap b){
        var px=new int[b.Width*b.Height];
        var info=b.LockBits(new Rectangle(0,0,b.Width,b.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
        Marshal.Copy(info.Scan0,px,0,px.Length);
        b.UnlockBits(info);
        return px;
    }
    static int Luz(int p){
        return ((p>>16&255)*28+(p>>8&255)*53+(p&255)*19)/100;
    }
    static int[] Niveis(int[] px){
        int[] hist=new int[256];
        int total=0;
        foreach(int p in px){
            int r=p>>16&255,g=p>>8&255,b=p&255;
            if((uint)p>>24<225 || b-g<12 || b<r-12)continue;
            hist[Luz(p)]++;
            total++;
        }
        if(total==0)throw new Exception("Sem amostras da quitina");
        var niveis=new List<int>{0};
        int soma=0,k=0;
        foreach(int q in new int[]{10,35,60,82,95,99}){
            while(soma<total*q/100 && k<256)soma+=hist[k++];
            niveis.Add(k);
        }
        niveis.Add(255);
        return niveis.ToArray();
    }
    static void IgualarLuz(Bitmap folha,int v){
        int[] alvo;
        using(var refImg=new Bitmap("arte/sprites/repouso_"+vistas[v]+".png"))alvo=Niveis(Ler(refImg));
        var px=Ler(folha);
        var fonte=Niveis(px);
        var delta=new double[256];
        for(int j=1;j<fonte.Length;j++){
            int x=fonte[j-1],y=fonte[j];
            for(int m=x;m<y;m++){
                double d=alvo[j-1]+(alvo[j]-alvo[j-1])*(double)(m-x)/(y-x)-m;
                delta[m]=Math.Max(-21,Math.Min(21,d));
            }
        }
        for(int i=0;i<px.Length;i++){
            int p=px[i],r=p>>16&255,g=p>>8&255,b=p&255;
            if(b<=g || r-b>=45)continue;
            double d=delta[Luz(p)]*Rampa((b-g)/15.0)*Rampa((45+b-r)/30.0);
            int resultado=p & unchecked((int)0xff000000);
            for(int c=0;c<3;c++){
                int shift=16-c*8;
                double valor=(p>>shift&255)+d*(c==0?1.24:c==1?.66:1.52);
                resultado|=Math.Max(0,Math.Min(255,(int)Math.Round(valor)))<<shift;
            }
            px[i]=resultado;
        }
        var info=folha.LockBits(new Rectangle(0,0,folha.Width,folha.Height),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);
        Marshal.Copy(px,0,info.Scan0,px.Length);folha.UnlockBits(info);
    }
    // Ordem de exposição. Os índices começam em 1 nas folhas originais.
    // Sinal negativo espelha o desenho inteiro nas vistas simétricas.
    static Dictionary<string,int[]> ordens=new Dictionary<string,int[]> {
        {"caminhada_0",new[]{1,2,3,4,5,6,7,22,21,20,19,18,24,8,9,10,11,12,13,14,15,16,17,-23}},
        {"caminhada_4",new[]{1,23,2,3,4,5,6,-13,-21,-20,7,15,16,8,9,10,-11,-12,18,19,17,-14,-22,24}},
        {"corrida_0",new[]{1,2,3,4,5,14,15,-7,16,-6,8,9,10,11,12,13}},
        {"corrida_4",new[]{1,2,3,4,13,14,16,15,-12,8,7,6,5,10,-11,-9}}
    };
    // Dois impulsos de corrida. A sombra e a colisão permanecem no chão.
    static readonly int[] voo={0,0,4,10,14,7,0,0};
    // O centro da caixa muda ao esticar uma perna ou erguer o braço.
    // Medir o capacete para estabilizar o desenho inteiro, sem deformar a pose.
    static double CentroCapacete(Bitmap b){
        double total=0;
        int linhas=0;
        for(int y=b.Height/10;y<b.Height/5;y++){
            int l=0,r=b.Width-1;
            while(l<r && b.GetPixel(l,y).A<150)l++;
            while(r>l && b.GetPixel(r,y).A<150)r--;
            if(r-l<b.Width/5)continue;
            total+=(l+r+1)*.5;
            linhas++;
        }
        return linhas>0 ? total/linhas-b.Width*.5 : 0;
    }
    static bool Montar(int a,int v,string filtro){
        string chave=nomes[a]+"_"+v;
        string arquivo=pasta+"originais/"+chave+".png";
        string nome=nomes[a]+"_"+vistas[v],png="arte/sprites/"+nome+".png";
        int n=qtd[a],cols=n/4;
        if(!File.Exists(arquivo))return false;
        bool fazer=filtro=="todas" || filtro==chave || !File.Exists(png) || File.GetLastWriteTime(arquivo)>File.GetLastWriteTime(png);
        if(fazer)using(Bitmap b=new Bitmap(arquivo)){
            int[] labels,px;
            var figuras=Separar(b,out labels,out px).OrderBy(f=>f.Y).ToList();
            if(figuras.Count!=n){
                Console.WriteLine("REVISAR "+chave+" "+figuras.Count+"/"+n+" "+String.Join(" ",figuras.Select(f=>f.X+","+f.Y+":"+f.r.Width+"x"+f.r.Height)));
                return false;
            }
            var ordenadas=new List<Figura>();
            for(int linha=0;linha<4;linha++)
                ordenadas.AddRange(figuras.Skip(linha*cols).Take(cols).OrderBy(f=>f.X));
            var ordem=ordens.ContainsKey(chave)?ordens[chave]:Enumerable.Range(1,n).ToArray();
            if(!ordem.Select(i=>Math.Abs(i)).OrderBy(i=>i).SequenceEqual(Enumerable.Range(1,n)))
                throw new Exception(chave);
            var alturas=figuras.Select(f=>f.r.Height).OrderByDescending(i=>i).ToList();
            double escala=252.0/alturas[1];
            if(a==7)escala*=.96;
            escala=Math.Min(escala,Math.Min(280.0/alturas[0],356.0/figuras.Max(f=>f.r.Width)));
            Console.WriteLine("{0,-20} {1} desenhos; altura {2}-{3}; bordas {4}",chave,n,alturas.Last(),alturas.First(),figuras.Count(f=>f.r.X==0 || f.r.Y==0 || f.r.Bottom==b.Height || f.r.Right==b.Width));
            using(Bitmap folha=new Bitmap(W*8,H*(n/8)))
            using(Graphics g=Graphics.FromImage(folha)){
                g.PixelOffsetMode=PixelOffsetMode.HighQuality;
                g.InterpolationMode=InterpolationMode.HighQualityBicubic;
                for(int i=0;i<n;i++){
                    Figura f=ordenadas[Math.Abs(ordem[i])-1];
                    using(Bitmap parte=Isolar(f,b.Width,labels,px,a==7 && (v==0||v==4))){
                        if(ordem[i]<0)parte.RotateFlip(RotateFlipType.RotateNoneFlipX);
                        double k=escala;
                        // Uma única escala proporcional para cada pose completa.
                        if(a==0 || a==1 || a==2)k=Math.Min(267.0/parte.Height,Math.Min(356.0/parte.Width,escala*.4+(.6*252/parte.Height)));
                        bool gesto=a==2 && v==2;
                        if(gesto)k=251.0/parte.Height;
                        if(a==7)k=Math.Min(355.0/parte.Width,Math.Min(254.0/parte.Height,escala*.32+.68*242/parte.Height));
                        int largura=(int)Math.Round(k*parte.Width),altura=(int)Math.Round(k*parte.Height);
                        int x=(W-largura)/2;
                        if(a==0||a==7||gesto){
                            // Centros medidos nas cinco vistas do repouso.
                            double referencia=new double[]{0,13,25,15,2}[v];
                            if(a==7 && v!=0 && v!=4)referencia+=12;
                            double ajuste=(referencia-CentroCapacete(parte)*k)*(gesto?1:.86);
                            x=Math.Max(10,Math.Min(W-largura-10,x+(int)Math.Round(ajuste)));
                        }
                        int subida=a==7?voo[i%8]:0;
                        g.DrawImage(parte,new Rectangle(i%8*W+x,i/8*H+solo-altura-subida,largura,altura));
                    }
                }
                if(a==0 || a==7 || (a==2 && v==2))IgualarLuz(folha,v);
                folha.Save(png,ImageFormat.Png);
            }
        }
        ext.AppendLine("[ext_resource type=\"Texture2D\" path=\"res://"+png+"\" id=\""+nome+"\"]");
        anim.AppendLine("{\"frames\":[");
        for(int i=0;i<n;i++){
            string id=nome+"_"+i;
            sub.AppendLine("\n[sub_resource type=\"AtlasTexture\" id=\""+id+"\"]\natlas = ExtResource(\""+nome+"\")\nregion = Rect2("+i%8*W+", "+i/8*H+", "+W+", "+H+")");
            anim.AppendLine("{\"duration\":1.0,\"texture\":SubResource(\""+id+"\")}"+(i==n-1?"":","));
        }
        anim.AppendLine("],\"loop\":"+((a==0||a==1||a==7)?"true":"false")+",\"name\":&\""+nome+"\",\"speed\":"+(n/duracao[a]).ToString("F6",CultureInfo.InvariantCulture)+"},");
        return true;
    }
    static void Main(string[] args){
        Directory.CreateDirectory("arte/sprites");
        int feitos=0;
        // Índice 0 reservado às folhas antigas de caminhada. Só publicar a partir do repouso.
        foreach(int a in Enumerable.Range(1,nomes.Length-1))for(int v=0;v<5;v++)
            if(Montar(a,v,args.Length==0?"":args[0]))feitos++;
        Console.WriteLine("Folhas prontas: "+feitos+"/"+((nomes.Length-1)*vistas.Length));
        if(feitos==(nomes.Length-1)*vistas.Length)File.WriteAllText("personagem/animacoes.tres",ext.ToString()+sub+"\n[resource]\nanimations = [\n"+anim.ToString().TrimEnd('\n','\r',',')+"\n]\n");
    }
}
