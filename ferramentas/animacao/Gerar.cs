using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Text;

// Boneco de recorte: cada peça gira em torno da articulação sem esticar a textura.
class Gerar {
    const int W=432,H=400;
    const double Pi=Math.PI;
    static readonly string[] vistas={"frente","diagonal","lateral","costas_diagonal","costas"};
    static readonly string[] acoes={"caminhada","repouso","chifre","golpe","investida","casco","impacto"};
    static readonly int[] totais={24,32,24,16,16,16,16};
    static readonly int[,] limites={
        {53,20,312,239},{392,19,620,238},{687,14,862,240},{948,20,1172,237},{1235,20,1486,239},
        {44,282,312,498},{365,282,612,495},{672,284,865,489},{938,284,1175,491},{1234,284,1491,491},
        {105,529,252,765},{407,528,545,765},{696,530,822,765},{990,530,1131,765},{1282,529,1435,764},
        {104,812,227,991},{407,812,537,991},{688,813,831,990},{972,812,1104,990},{1294,812,1426,991}};
    static Bitmap casco,fonte,cabeca,tronco,braco,mao,perna,placa;
    static Graphics g;
    static int v,acao,perto;
    static double t,frontal,lado,peso,passada,ar,erguer,toque,ombroX,ombroY;
    static double S(double a){return Math.Sin(a);}
    static double C(double a){return Math.Cos(a);}
    static double Curva(double x){
        x=Math.Min(1,Math.Max(0,x)); return x*x*(3-2*x);
    }
    static Bitmap Peca(int linha){
        int i=linha*5+v;
        return fonte.Clone(new Rectangle(limites[i,0]-3,limites[i,1]-3,
            limites[i,2]-limites[i,0]+7,limites[i,3]-limites[i,1]+7),PixelFormat.Format32bppArgb);
    }
    static void Desenhar(Bitmap b,double x,double y,double angulo,double altura,double eixoX,double eixoY,bool inverter){
        var estado=g.Save();
        g.TranslateTransform((float)x,(float)y);
        g.RotateTransform((float)(angulo*180/Pi));
        float k=(float)(altura/(b.Height-6));
        g.ScaleTransform(inverter?-k:k,k);
        g.DrawImage(b,(float)(-eixoX*b.Width),(float)(-eixoY*b.Height),b.Width,b.Height);
        g.Restore(estado);
    }
    static void SepararBraco(){
        mao=(Bitmap)braco.Clone();
        placa=(Bitmap)braco.Clone();
        // Recorte arredondado do cotovelo, com margem de encaixe.
        double cx=new double[]{.48,.47,.45,.5,.5}[v]*mao.Width;
        for(int y=0;y<mao.Height;y++)for(int x=0;x<mao.Width;x++){
            double dx=(x-cx)/(mao.Height*.225);
            double topo=.664-.213*Math.Sqrt(Math.Max(0,1-dx*dx));
            if(y<topo*mao.Height)mao.SetPixel(x,y,Color.Transparent);
            double px=x/(double)mao.Width-.5, py=y/(double)mao.Height;
            double borda=.35-.065*(1-4*px*px);
            if(v==1 || v==2)borda-=.12*px;
            if(v==3)borda+=.12*px;
            if(py>borda)placa.SetPixel(x,y,Color.Transparent);
            double raio=Math.Sqrt(Math.Max(0,1-7*px*px));
            if(Math.Abs(px)>.375 || py>.57+.11*raio || py<.29-.15*raio)braco.SetPixel(x,y,Color.Transparent);
        }
    }
    static void Braco(int sinal){
        bool proximo=sinal==perto;
        double onda=passada*sinal;
        double gesto=proximo?erguer:0;
        double x=ombroX+sinal*76*frontal+(proximo?-9:8)*lado-sinal*gesto*6*frontal;
        double y=ombroY+(proximo?4:-4)*lado+onda*3*frontal-gesto*8;
        double direcao=v==2?1:sinal;
        double oscilar=onda*lado*(proximo?.72:.95);
        double a=oscilar-sinal*(.055+.048*ar+.07*onda*frontal);
        double b=oscilar-.10*lado+sinal*(.12-.36*onda*frontal);
        if(proximo && acao==2){
            // Ombro abre primeiro, depois a mão descreve um arco para dentro.
            double fim=new double[]{2.48,2.54,2.66,2.52,2.50}[v];
            a-=direcao*(fim*gesto+.10*toque);
            b-=direcao*((v==2?3.30:3.90)*gesto+.44*S(Pi*gesto)+.16*toque);
        }
        a+=impulso*(lado*.78-sinal*frontal*.32)+recolher*sinal*.52;
        b+=impulso*(lado*.51-sinal*frontal*.48)+recolher*sinal*.97;
        double tamanho=151-9*frontal*onda*(v>=3?-1:1);
        double comprimento=tamanho*.365;
        double ex=x-comprimento*S(a),ey=y+comprimento*C(a);
        bool virar=(v==0 || v==4)?sinal>0:!proximo;
        Desenhar(braco,x,y,a,tamanho,.5,.214,virar);
        Desenhar(placa,x,y,a*.28,tamanho,.5,.214,virar);
        Desenhar(mao,ex,ey,b,tamanho,.5,.579,virar);
    }
    static void Perna(int sinal){
        double fase=t+(sinal==1?0:Pi);
        double levantar=acao==0?Math.Pow(Math.Max(0,C(fase)),2):0;
        double avanco=passada*sinal;
        double x=sinal*34*frontal+avanco*lado*44+(sinal==perto?1:-1)*lado*5;
        double y=365+avanco*frontal*10*(v>=3?-1:1)-levantar*18-(sinal==perto?0:lado*8);
        double rot=-avanco*lado*.14+levantar*lado*.16;
        Desenhar(perna,x,y,rot,111,.5,.978,v==3 || (sinal>0 && (v==0||v==4)));
    }
    static Bitmap Piscar(double fechar){
        if(v>=3 || fechar<=0)return cabeca;
        Bitmap b=(Bitmap)cabeca.Clone();
        for(int y=145;y<201;y++)for(int x=1;x<b.Width-1;x++){
            Color c=b.GetPixel(x,y);
            if(c.R>118 && c.G>59 && c.R>c.B*1.42 && x>b.Width*.24 && x<b.Width*.865){
                double faixa=Math.Abs(y-(v==2?178:168));
                double k=Curva((faixa-18*(1-fechar)+2)/2);
                if(k>0)b.SetPixel(x,y,Color.FromArgb(c.A,(int)(c.R*(1-k)+48*k),(int)(c.G*(1-k)+18*k),(int)(c.B*(1-k)+54*k)));
            }
        }
        return b;
    }
    static double impulso,recolher;
    static void Quadro(int i){
        double u=(i+.5)/totais[acao]; t=u*2*Pi;
        passada=acao==0?S(t):0;
        peso=acao==0?C(t)*4:0;
        ar=acao==1?.5-.5*C(t):0;
        erguer=acao==2?Curva(u/.36)*Curva((1-u)/.36):0;
        toque=acao==2?S((u-.36)*Pi*14)*Curva((u-.30)/.1)*Curva((.70-u)/.1):0;
        double subir=acao==0?-5*C(2*t):(-5*ar+2*erguer);
        double inclinar=acao==0?.042*S(t-.4):(.017*S(t)+.05*erguer*perto);
        impulso=0; recolher=0;
        double mergulho=0;
        if(acao==3){
            // Preparar, projetar os chifres, recuperar a guarda.
            impulso=Curva((u-.21)/.21)*Curva((1-u)/.5)-.34*S(Pi*Curva(u/.34));
            mergulho=impulso*.74+.2*S(Pi*u);
        }else if(acao==4){
            impulso=Curva(u/.24)*Curva((1-u)/.22);
            passada=.72*S(2*t)*impulso;
            mergulho=impulso*(.88+.045*C(4*t));
        }else if(acao==5){
            recolher=Curva(u);
            subir=80*recolher;
            mergulho=recolher*.6;
        }else if(acao==6){
            // A primeira metade é a carga, o contato ocorre no quadro 11.
            double preparar=Curva(u/.46)*Curva((.67-u)/.17);
            double bater=Curva((u-.50)/.17)*Curva((1-u)/.32);
            impulso=-.69*preparar+.78*bater;
            mergulho=-.08*preparar+1.25*bater;
            subir=3*preparar+28*bater;
        }
        if(acao>=3){
            inclinar=.28*lado*impulso+.025*S(t);
            peso=lado*impulso*26;
            subir+=impulso*12;
        }
        ombroX=peso+inclinar*40; ombroY=200+subir;
        var corpo=g.Save();
        if(acao==5){g.TranslateTransform(0,300);g.ScaleTransform((float)(1-.66*recolher),(float)(1-.66*recolher));g.TranslateTransform(0,-300);}
        if(passada*(v==4?-1:1)>0 && frontal>.9){Perna(-1);Perna(1);}
        else if(frontal>.9){Perna(1);Perna(-1);}
        else{Perna(-perto);Perna(perto);}
        if(lado>.1)Braco(-perto);
        Desenhar(tronco,peso,236+subir,inclinar,162,.5,.5,v==3);
        if(lado<.1)Braco(-perto);
        double fechar=acao==1?Curva((u-.67)/.06)*Curva((.82-u)/.06):0;
        Bitmap rosto=Piscar(fechar);
        double ang=mergulho*lado*.73+inclinar*.6+.027*S(t-.25)+perto*(.075*erguer+.025*toque);
        Desenhar(rosto,ombroX+lado*(v==3?4:9)+mergulho*lado*6,186+subir+mergulho*(59+22*frontal)+ar*2+erguer*4+fechar*3,ang,156,.5,.966,false);
        if(rosto!=cabeca)rosto.Dispose();
        Braco(perto); g.Restore(corpo);
        if(acao==5 && u>.1){
            double defesa=Curva((u-.1)/.74);
            Desenhar(casco,0,338-78*defesa,.025*S(t+v*.6),15+190*defesa,.5,.5,false);
        }
    }
    static void Main(){
        fonte=new Bitmap("ferramentas/animacao/partes.png");
        v=4; casco=Peca(1); Directory.CreateDirectory("arte/animado");
        var ext=new StringBuilder("[gd_resource type=\"SpriteFrames\" format=3]\n");
        var sub=new StringBuilder();var anim=new StringBuilder();
        using(var amostra=new Bitmap(W*5,H*5))
        using(var ver=Graphics.FromImage(amostra)){
        for(v=0;v<5;v++){
            cabeca=Peca(0);tronco=Peca(1);braco=Peca(2);perna=Peca(3);SepararBraco();
            frontal=Math.Abs(C(v*Pi/4));lado=S(v*Pi/4);perto=v==1||v==2?-1:1;
            for(acao=0;acao<acoes.Length;acao++){
                string nome=acoes[acao]+"_"+vistas[v];
                string png="arte/animado/"+nome+".png";
                int n=totais[acao];
                ext.AppendLine("[ext_resource type=\"Texture2D\" path=\"res://"+png+"\" id=\""+nome+"\"]");
                anim.AppendLine("{\"frames\": [");
                using(var atlas=new Bitmap(W*8,H*(n/8)))
                using(g=Graphics.FromImage(atlas)){
                    g.InterpolationMode=InterpolationMode.HighQualityBicubic;
                    g.PixelOffsetMode=PixelOffsetMode.HighQuality;
                    for(int i=0;i<n;i++){
                        int x=i%8*W,y=i/8*H;
                        g.ResetTransform();g.TranslateTransform(x+W/2,y);
                        Quadro(i);
                        int linha=acao==1 && i==0?0:acao==0 && i==5?1:acao==0 && i==17?2:acao==2 && i==4?3:acao==2 && i==11?4:-1;
                        if(linha>=0)ver.DrawImage(atlas,new Rectangle(v*W,linha*H,W,H),new Rectangle(x,y,W,H),GraphicsUnit.Pixel);
                        string id=nome+"_"+i;
                        sub.AppendLine("\n[sub_resource type=\"AtlasTexture\" id=\""+id+"\"]\natlas = ExtResource(\""+nome+"\")\nregion = Rect2("+x+", "+y+", "+W+", "+H+")");
                        anim.AppendLine("{\"duration\": 1.0, \"texture\": SubResource(\""+id+"\")}"+(i==n-1?"":","));
                    }
                    atlas.Save(png,ImageFormat.Png);
                }
                anim.AppendLine("], \"loop\": "+(acao>=2?"false":"true")+", \"name\": &\""+nome+"\", \"speed\": "+new string[]{"24.0","16.0","17.142857","32.0","32.0","64.0","20.0"}[acao]+"},");
            }
            cabeca.Dispose();tronco.Dispose();braco.Dispose();mao.Dispose();perna.Dispose();placa.Dispose();
        }
        amostra.Save("ferramentas/animacao/previa.png",ImageFormat.Png);
        }
        File.WriteAllText("personagem/animacoes.tres",ext.ToString()+sub+"\n[resource]\nanimations = [\n"+anim.ToString().TrimEnd('\n','\r',',')+"\n]\n");
    }
}



