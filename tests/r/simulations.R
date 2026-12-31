# Simulations with no true effect, behind several choices in the tool (see README).
suppressPackageStartupMessages({library(limma);library(edgeR);library(fgsea);library(pROC);library(irr);library(DESeq2);library(lmerTest);library(BiocParallel)}); register(SerialParam()); set.seed(7)
rate<-function(p) sprintf("%.3f",mean(p<.05,na.rm=TRUE))
# 1 signed-rank: skewed paired differences, mean 0 / median 0
f<-function(n,shift){p<-replicate(4000,{x<-rexp(n)-shift; c(t=t.test(x)$p.value,w=wilcox.test(x)$p.value,s=binom.test(sum(x>0),n)$p.value)}); apply(p,1,rate)}
cat("1 paired skewed, true MEDIAN diff=0 (n=30,100):\n"); print(rbind(f(30,log(2)),f(100,log(2)))); cat("  true MEAN diff=0:\n"); print(rbind(f(30,1),f(100,1)))
# 2 gene sets with modest inter-gene correlation, no DE, 5v5
G<-2000; sets<-split(paste0("g",1:G),rep(1:40,each=50)); des<-cbind(1,rep(0:1,each=5))
for(rho in c(0,.05,.1)){ r<-replicate(60,{ z<-matrix(rnorm(40*10),40)[rep(1:40,each=50),]; y<-sqrt(rho)*z+sqrt(1-rho)*matrix(rnorm(G*10),G); rownames(y)<-paste0("g",1:G)
  st<-eBayes(lmFit(y,des))$t[,2]; idx<-ids2indices(sets,rownames(y))
  a<-suppressWarnings({sink(nullfile());zz<-suppressMessages(fgsea(sets,st,nproc=1,eps=0));sink();zz})$pval; b<-cameraPR(st,idx,sort=FALSE)$PValue; c<-camera(y,idx,des,inter.gene.cor=NA,sort=FALSE)$PValue; c(mean(a<.05),mean(b<.05),mean(c<.05))}); cat(sprintf("2 rho=%.2f  fgsea %.3f  cameraPR(0.01) %.3f  camera(estimated) %.3f\n",rho,mean(r[1,]),mean(r[2,]),mean(r[3,])))}
a<-replicate(2000,{y<-rep(0:1,20);x<-rnorm(40);c(suppressMessages(auc(roc(y,x))),suppressMessages(auc(roc(y,x,levels=c(0,1),direction="<"))))}); cat("3 mean AUC useless marker: auto",round(mean(a[1,]),3)," fixed",round(mean(a[2,]),3),"\n")
# 4 numeric patient id
cd<-data.frame(patient=rep(1:6,2),condition=factor(rep(c("n","t"),each=6))); cat("4 design columns: numeric id",ncol(model.matrix(~patient+condition,cd)),"; factor id",ncol(model.matrix(~factor(patient)+condition,cd)),"\n")
pb<-rowMeans(sapply(1:3,function(k){mu<-rexp(1500,1/300)+20; pe<-matrix(exp(rnorm(1500*6,0,.6)),1500)[,rep(1:6,2)]; fc<-c(rep(2,150),rep(1,1350)); m<-mu*pe; m[,7:12]<-m[,7:12]*fc; cn<-matrix(rnbinom(1500*12,mu=m,size=20),1500); storage.mode(cn)<-"integer"
 g<-function(cdd){suppressMessages(suppressWarnings({x<-DESeqDataSetFromMatrix(cn,cdd,~patient+condition);x<-DESeq(x,quiet=TRUE);r<-results(x)$padj}));sum(r[1:150]<.05,na.rm=TRUE)}
 cf<-cd;cf$patient<-factor(cf$patient);c(num=g(cd),fac=g(cf))})); cat("  true DE genes found of 150: numeric",pb[1]," factor",pb[2],"\n")
# 5 weighted kappa with text labels
lab<-c("mild","moderate","severe","none"); r1<-sample(0:3,200,TRUE); r2<-pmin(3,pmax(0,r1+sample(c(-1,0,0,1),200,TRUE))); L<-c("none","mild","moderate","severe")
cat("5 weighted kappa numeric",round(kappa2(cbind(r1,r2),"squared")$value,3)," text labels",round(kappa2(data.frame(L[r1+1],L[r2+1]),"squared")$value,3),"\n")
# 6 random intercept only vs AR1 truth: interaction type I
p<-replicate(300,{n<-40;id<-rep(1:n,each=5);t<-rep(0:4,n);g<-rep(0:1,each=n*5/2);e<-as.vector(replicate(n,as.numeric(arima.sim(list(ar=.8),5,n.start=50))));y<-e;m<-suppressMessages(suppressWarnings(lmer(y~g*t+(1|id))));coef(summary(m))["g:t",5]}); cat("6 random-intercept-only slope interaction type I:",rate(p),"\n")
# 7 cell-level vs sample-level null, 3v3, 300 cells each
p<-replicate(1500,{s<-rep(rnorm(6,0,.3),each=300);x<-s+rnorm(1800);g<-rep(0:1,each=900);c(wilcox.test(x~g)$p.value,t.test(tapply(x,rep(1:6,each=300),mean)~rep(0:1,each=3))$p.value)});cat("7 null: cells as n",rate(p[1,])," samples as n",rate(p[2,]),"\n")
# 8 MMRM: type I error of the group-by-time test
suppressPackageStartupMessages(library(mmrm)); set.seed(3)
p<-replicate(200,{n<-40;d<-data.frame(id=factor(rep(1:n,each=4)),time=factor(rep(1:4,n)),group=factor(rep(0:1,each=n*2)),baseline=rep(rnorm(n),each=4));d$y<-as.vector(replicate(n,as.numeric(arima.sim(list(ar=.8),4,n.start=50))));m<-mmrm(y~group*time+baseline+us(time|id),d);K<-matrix(0,3,length(coef(m)));K[cbind(1:3,grep("group1:time",names(coef(m))))]<-1;df_md(m,K)$p_val});cat("mmrm interaction type I",mean(p<.05),"\n")
# 9 Designs with several observations per unit, crossover, interaction and one-sample tests
suppressPackageStartupMessages({library(lmerTest)}); set.seed(11); options(warn=-1)
rate<-function(p) sprintf("%.3f",mean(p<.05,na.rm=TRUE)); R<-1000
q<-function(e) suppressMessages(e)
krp<-function(m,t) coef(summary(m,ddf="Kenward-Roger"))[t,"Pr(>|t|)"]
# A subsamples: 4 v 4 animals, 30 cells, ICC 0.3, no true effect
A<-replicate(R,{a<-rnorm(8,0,sqrt(.3));d<-data.frame(animal=factor(rep(1:8,each=30)),group=rep(c("c","t"),each=120));d$y<-a[d$animal]+rnorm(240,0,sqrt(.7))
 s<-aggregate(y~animal+group,d,mean);c(cell=t.test(y~group,d)$p.value,mean=t.test(y~group,s)$p.value,lmm=krp(q(lmer(y~group+(1|animal),d)),"groupt"))})
cat("A cells as n / animal means / mixed model:",apply(A,1,rate),"\n")
# B cages: treatment per cage, 4 v 4 cages of 4, ICC .3
B<-replicate(R,{a<-rnorm(8,0,sqrt(.3));d<-data.frame(cage=factor(rep(1:8,each=4)),group=rep(c("c","t"),each=16));d$y<-a[d$cage]+rnorm(32,0,sqrt(.7))
 s<-aggregate(y~cage+group,d,mean);c(t.test(y~group,d)$p.value,t.test(y~group,s)$p.value,krp(q(lmer(y~group+(1|cage),d)),"groupt"))})
cat("B animals as n / cage means / mixed model:",apply(B,1,rate),"\n")
# C technical replicates: 3 v 3 samples, 3 wells
C<-replicate(R,{b<-rnorm(6,0,.6);d<-data.frame(s=rep(1:6,each=3),g=rep(c("c","t"),each=9));d$y<-b[d$s]+rnorm(18,0,.15);s<-aggregate(y~s+g,d,mean);c(t.test(y~g,d)$p.value,t.test(y~g,s)$p.value,t.test(y~g,s,var.equal=TRUE)$p.value)})
cat("C wells as n / Welch on sample means / Student on sample means:",apply(C,1,rate),"\n")
# D crossover: no treatment effect, period effect 1 SD, unequal sequences 14 v 6
D<-replicate(R*5,{n<-20;u<-rnorm(n,0,1);sq<-rep(c("AB","BA"),c(14,6));d<-data.frame(id=factor(rep(1:n,2)),period=factor(rep(1:2,each=n)),sequence=rep(sq,2));d$treatment<-ifelse(d$period=="1",substr(d$sequence,1,1),substr(d$sequence,2,2));d$y<-u[d$id]+(d$period=="2")*.8+rnorm(2*n,0,.7)
 w<-reshape(d[,c("id","treatment","y")],idvar="id",timevar="treatment",direction="wide");c(unp=t.test(y~treatment,d)$p.value,pai=t.test(w$y.A,w$y.B,paired=TRUE)$p.value,lmm=krp(q(lmer(y~treatment+period+sequence+(1|id),d)),"treatmentB"))})
cat("D unpaired / paired without period / mixed model with period:",apply(D,1,rate),"\n")
D2<-replicate(R,{n<-20;u<-rnorm(n,0,1);sq<-rep(c("AB","BA"),10);d<-data.frame(id=factor(rep(1:n,2)),period=factor(rep(1:2,each=n)),sequence=rep(sq,2));d$treatment<-ifelse(d$period=="1",substr(d$sequence,1,1),substr(d$sequence,2,2));d$y<-u[d$id]+.5*(d$treatment=="B")+rnorm(2*n,0,.7);c(t.test(y~treatment,d)$p.value,krp(q(lmer(y~treatment+period+sequence+(1|id),d)),"treatmentB"))})
cat("D2 power, true effect .5: unpaired / mixed model:",apply(D2,1,rate),"\n")
# E equal true effects in both genotypes; 'significant in one only' vs interaction test
E<-replicate(R,{n<-12;d<-expand.grid(i=1:n,treatment=c("veh","drug"),genotype=c("WT","KO"));d$y<-.8*(d$treatment=="drug")+rnorm(4*n);p<-sapply(c("WT","KO"),function(g)t.test(y~treatment,d[d$genotype==g,])$p.value);c(xor=as.numeric(xor(p[1]<.05,p[2]<.05)),int=coef(summary(lm(y~treatment*genotype,d)))[4,4])})
cat("E one significant, other not:",mean(E[1,])," interaction test:",rate(E[2,]),"\n")
# F fold change to control mean, then one-sample t-test against 1; no true effect
F1<-replicate(R*4,{n<-4;ct<-rlnorm(n,0,.4);tr<-rlnorm(n,0,.4);c(t.test(tr/mean(ct),mu=1)$p.value,t.test(log(tr),log(ct))$p.value)})
F2<-replicate(R*4,{n<-20;ct<-rlnorm(n,0,.4);tr<-rlnorm(n,0,.4);t.test(tr/mean(ct),mu=1)$p.value})
cat("F one-sample vs 1 after dividing by control mean / Welch on logs:",apply(F1,1,rate)," same one-sample test with n = 20:",rate(F2),"\n")
