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
