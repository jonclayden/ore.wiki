# Regular expression benchmark script for R
# by Jon Clayden, 1 December 2014

library(ore)
library(stringi)
library(microbenchmark)

text <- readLines("pg1661.txt", encoding="UTF-8")

regexes <- c("Sherlock",
             "^Sherlock",
             "Sherlock$",
             "a[^x]{20}b",
             "Holmes|Watson",
             ".{0,3}(Holmes|Watson)",
             "[a-zA-Z]+ing",
             "^[a-zA-Z]{0,4}ing[^a-zA-Z]",
             "[a-zA-Z]+ing$",
             "^[a-zA-Z ]{5,}$",
             "^.{16,20}$",
             "([a-f](.[d-m].){0,2}[h-n]){2}",
             "([A-Za-z]olmes|[A-Za-z]atson)[^a-zA-Z]",
             "\"[^\"]{0,30}[?!\\.]\"",
             "Holmes.{10,60}Watson|Watson.{10,60}Holmes")

methods <- c("base", "ore", "ore (precompiled)", "stringi")

run <- function (vector = FALSE)
{
    results <<- NULL
    
    if (!vector)
        text <- paste(text, collapse="\n")
    
    for (regex in regexes)
    {
        cat(paste(regex, "\n", sep=""))
        
        if (vector)
        {
            stringiOpts <- NULL
            prefixedRegex <- regex
        }
        else
        {
            stringiOpts <- stri_opts_regex(multiline=TRUE)
            prefixedRegex <- paste("(?m)", regex, sep="")
        }
        
        compiledRegex <- ore(regex, encoding="UTF-8")
        
        r1 <- microbenchmark(gregexpr(prefixedRegex, text, perl=TRUE), times=10L)
        r2 <- microbenchmark(ore.search(regex, text, all=TRUE), times=10L)
        r3 <- microbenchmark(ore.search(compiledRegex, text, all=TRUE), times=10L)
        r4 <- microbenchmark(stri_locate_all_regex(text, regex, opts_regex=stringiOpts), times=10L)
        
        median <- sapply(list(r1,r2,r3,r4), function(i) median(i$time/1000))
        q1 <- sapply(list(r1,r2,r3,r4), function(i) quantile(i$time/1000,0.25))
        q3 <- sapply(list(r1,r2,r3,r4), function(i) quantile(i$time/1000,0.75))
        
        results <<- rbind(results, data.frame(regex=regex,method=methods,median=median,q1=q1,q3=q3))
    }
}

plot <- function (log = TRUE)
{
    require(ggplot2)
    
    dev.new()
    
    plot <- ggplot(results, aes(x=method,y=median,fill=method)) + geom_bar(stat="identity") + geom_errorbar(aes(ymin=q1,ymax=q3)) + coord_flip() + facet_wrap(~regex) + xlab("") + ylab(expression(paste("time, ",mu,"s"))) + theme(strip.text=element_text(size=rel(0.5)))
    
    if (log)
        print(plot + scale_y_log10())
    else
        print(plot)
}
