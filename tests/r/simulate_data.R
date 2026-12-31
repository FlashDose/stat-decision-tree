suppressPackageStartupMessages({library(jsonlite)})
set.seed(1)
mk <- function(id){
 e <- new.env(parent=globalenv()); n <- 120
 base <- data.frame(id=1:n, group=factor(rep(c("ctrl","trt"),each=n/2)), age=rnorm(n,60,8), sex=factor(sample(c("F","M"),n,TRUE)))
 base$baseline <- rnorm(n,140,12); base$post <- 0.6*base$baseline+50-4*(base$group=="trt")+rnorm(n,0,8); base$y <- base$post
 base$event <- rbinom(n,1,plogis(-1+0.8*(base$group=="trt"))); base$x <- rnorm(n)
 base$before <- base$baseline; base$after <- base$post
 base$test_a <- sample(0:1,n,TRUE); base$test_b <- ifelse(runif(n)<.8,base$test_a,1); base$patient <- rep(1:40,each=3)
 base$time <- rexp(n,0.05*ifelse(base$group=="trt",.6,1)); base$status <- rbinom(n,1,.7); base$stage <- factor(sample(1:3,n,TRUE)); base$expr <- rnorm(n)
 base$followup <- runif(n,.5,2); base$n <- MASS::rnegbin(n,2*base$followup,1.5); base$score <- sample(0:4,n,TRUE)
 base$disease <- rbinom(n,1,.5); base$marker1 <- base$disease+rnorm(n); base$marker2 <- .5*base$disease+rnorm(n)
 base$a <- rnorm(n,50,10); base$b <- base$a+rnorm(n,1,2); base$rater1 <- sample(1:4,n,TRUE); base$rater2 <- pmin(4,pmax(1,base$rater1+sample(-1:1,n,TRUE)))
 d <- base
 if(id=="multi"){ d$group <- factor(rep(c("A","B","C"),each=n/3)) }
 if(id=="mixed"){ d <- merge(base[,c("id","group","baseline")], data.frame(time=c(4,8,12,24))); d$y <- d$baseline+rnorm(n,0,6)[d$id]+d$time*ifelse(d$group=="trt",-.5,0)+rnorm(nrow(d),0,4)}
 if(id=="glmm"){ d <- merge(base[,c("id","group")], data.frame(time=1:4)); u<-rnorm(n); d$event <- rbinom(nrow(d),1,plogis(-.5+u[d$id]+.3*d$time*(d$group=="trt"))); d<-d[order(d$id,d$time),]}
 if(id=="comp") d$status <- sample(0:2,n,TRUE)
 if(id=="subsample"){ d <- data.frame(animal=factor(rep(1:8,each=20)), group=rep(c("ctrl","trt"),each=80)); d$y <- rnorm(8)[d$animal]+rnorm(160) }
 if(id=="cluster"){ d <- data.frame(cage=factor(rep(1:8,each=4)), group=rep(c("ctrl","trt"),each=16), sex=rep(c("F","M"),16)); d$y <- rnorm(8)[d$cage]+rnorm(32) }
 if(id=="techrep"){ d <- data.frame(sample=factor(rep(1:8,each=3)), group=rep(c("ctrl","trt"),each=12)); d$ct_target <- 25+rnorm(8)[d$sample]+rnorm(24,0,.1); d$ct_ref <- 18+rnorm(24,0,.1) }
 if(id=="crossover"){ d <- data.frame(id=factor(rep(1:20,2)), period=rep(1:2,each=20), sequence=rep(rep(c("AB","BA"),each=10),2)); d$treatment <- ifelse(d$period==1,substr(d$sequence,1,1),substr(d$sequence,2,2)); d$y <- rnorm(20)[d$id]+.3*d$period+.5*(d$treatment=="B")+rnorm(40) }
 if(id=="effectdiff"){ d$treatment <- d$group; d$subgroup <- sample(c("WT","Het","Hom"),n,TRUE) }
 if(id=="onesample"){ d <- data.frame(y=rnorm(20,54,8)) }
 e$d <- d
 bulk <- function(ns,cd){G<-2000; mu<-rexp(G,1/200)+5; cn<-matrix(MASS::rnegbin(G*ns,rep(mu,ns),5),G); rownames(cn)<-paste0("g",1:G); colnames(cn)<-rownames(cd); cn}
 if(id %in% c("norep")){e$cpm_a<-rexp(100);e$cpm_b<-rexp(100)}
 cd <- function(df){rownames(df)<-paste0("s",seq_len(nrow(df)));df}
 if(id %in% c("de","pca")){e$coldata<-cd(data.frame(batch=factor(rep(1:3,4)),condition=factor(rep(c("ctrl","trt"),each=6)))); e$counts<-bulk(12,e$coldata)}
 if(id=="large"){e$coldata<-cd(data.frame(age=rnorm(100,60,8),sex=factor(sample(c("F","M"),100,TRUE)),group=factor(rep(c("ctrl","trt"),50)))); e$counts<-bulk(100,e$coldata)}
 if(id=="depair"){e$coldata<-cd(data.frame(patient=rep(1:6,2),condition=rep(c("before","after"),each=6))); e$counts<-bulk(12,e$coldata)}
 if(id=="derep"){e$coldata<-cd(data.frame(patient=factor(rep(1:8,3)),time=factor(rep(c("t0","t1","t2"),each=8)))[-c(3,20),]); e$counts<-bulk(22,e$coldata); suppressMessages({library(edgeR)}); y<-calcNormFactors(DGEList(e$counts)); e$v<-limma::voom(y,model.matrix(~time,e$coldata))}
 if(id=="lrt"){e$coldata<-cd(data.frame(genotype=factor(rep(c("WT","KO"),each=8)),treatment=factor(rep(c("ctrl","drug"),8)))); e$counts<-bulk(16,e$coldata)}
 if(id=="pca"){suppressMessages(library(DESeq2)); e$dds<-DESeq2::DESeqDataSetFromMatrix(e$counts,e$coldata,~batch+condition)}
 if(id %in% c("marker","pseudo","scnorep","compo","score")){
  suppressMessages(library(Seurat)); G<-1200; nc<-2400; smp<-factor(rep(paste0("p",1:6),each=nc/6)); ct<-factor(sample(c("T","B","Mono"),nc,TRUE))
  mu<-matrix(rexp(G*3,1.5),G,3); m<-matrix(rnbinom(G*nc,mu=mu[,as.integer(ct)],size=1),G); rownames(m)<-c("GENE",paste0("g",2:G)); colnames(m)<-paste0("c",1:nc)
  o<-CreateSeuratObject(as(m,"dgCMatrix")); o$sample<-as.character(smp); o$celltype<-as.character(ct); o$condition<-ifelse(as.integer(smp)<=3,"ctrl","dis"); o$score<-rnorm(nc); o$donor<-o$sample; if(id %in% c("compo","score")){o$donor<-paste0("d",(as.integer(smp)-1)%%3+1); o$condition<-ifelse(as.integer(smp)<=3,"pre","post")}; Idents(o)<-"celltype"; o<-NormalizeData(o,verbose=FALSE); e$obj<-o
  if(id=="pseudo"){suppressMessages(library(SingleCellExperiment)); s<-SingleCellExperiment(list(counts=as(m,"dgCMatrix")),colData=DataFrame(ct=ct,smp=smp,cond=factor(o$condition),patient=(as.integer(smp)-1)%%3+1)); e$sce<-muscat::prepSCE(s,kid="ct",gid="cond",sid="smp",drop=FALSE)}
 }
 if(id=="ora"){suppressMessages(library(org.Hs.eg.db)); k<-keys(org.Hs.eg.db,"SYMBOL"); set.seed(2); im<-unique(AnnotationDbi::select(org.Hs.eg.db,"GO:0006955","SYMBOL","GOALL")$SYMBOL); e$tested<-unique(c(im,sample(k,8000))); e$sig<-sample(im,150)}
 if(id=="gsea"){g<-paste0("g",1:5000); e$ranked<-setNames(rnorm(5000),g); e$sets<-lapply(1:20,function(i)sample(g,50)); names(e$sets)<-paste0("set",1:20); e$ranked[e$sets[[1]]]<-e$ranked[e$sets[[1]]]+1}
 if(id=="gsea"){G<-paste0("g",1:5000); m<-matrix(rnorm(5000*10),5000,dimnames=list(G,NULL)); m[e$sets[[1]],6:10]<-m[e$sets[[1]],6:10]+1; e$v<-m; e$coldata<-data.frame(group=factor(rep(c("a","b"),each=5)))}
 if(id=="rare"){e$Z<-cbind(matrix(rbinom(600*20,2,.004),600),rbinom(600,2,.3)); e$y<-rbinom(600,1,.15); e$PC1<-rnorm(600);e$PC2<-rnorm(600)}
 if(id=="somatic"){e$genes<-c("TP53","KRAS","ZERO"); e$group<-factor(rep(c("A","B"),40)); e$tmb<-rexp(80,1/5)+.1; e$mutated<-cbind(TP53=runif(80)<.5,KRAS=runif(80)<.2,ZERO=FALSE)}
 e
}
