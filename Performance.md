_**Please note:** an updated version of this benchmark is available as an [R Markdown document](https://github.com/jonclayden/regex-performance) that can be easily run locally. Contributions of code or results (via pull request to that repo) are welcome._

---

Interfaces to at least three regular expression libraries are available to R users: PCRE, which is used by base R, ICU(4C), used by the `stringi` package, and Onigmo, via the `ore` package. This page explores how the performance of the latter measures up to the other two.

Benchmarking regular expressions is notoriously difficult, as performance will depend on the exact test strings and regex patterns used. There are typically some pathological regular expressions which will degrade performance dramatically, but these are likely to be different for different libraries. So this benchmark only aims to be indicative rather than definitive. Notably, it tests only on one platform. Nevertheless, it should give some idea about relative real-world performance.

## Set-up

These tests were performed on 2013 MacBook Air with a 1.7 GHz Core i7 processor and 8 GiB RAM, running OS X 10.10, "Yosemite". The GNU compiler collection version 4.9.1, including `gfortran`, was installed via [Homebrew](http://brew.sh), and R was compiled from source using the configuration parameters

```
./configure --with-blas="-framework Accelerate" --with-lapack --with-system-zlib --without-internal-tzcode --enable-memory-profiling --with-tcl-config=/System/Library/Frameworks/Tcl.framework/tclConfig.sh --with-tk-config=/System/Library/Frameworks/Tk.framework/tkConfig.sh CC=clang CXX=clang++ F77=gfortran-4.9 FC=gfortran-4.9 OBJC=clang CFLAGS="-mtune=native -g -O2" CXXFLAGS="-mtune=native -g -O2" FFLAGS="-mtune=native -g -O2" FCFLAGS="-mtune=native -g -O2"
```

The `ore` and `stringi` packages were installed from source using the same compilers and flags. Each package included its client regex library, and the versions of each package and the corresponding libraries were as follows.

| Package name | Package version | Library name | Library version |
| ------------ | --------------- | ------------ | --------------- |
| base         | 3.1.2           | PCRE         | 8.35            |
| stringi      | 0.3-1           | ICU4C        | 54.1            |
| ore          | 1.0.5           | Onigmo       | 5.15.0          |

## Test cases

The test cases used here are heavily influenced by previous performance comparisons [here](http://sljit.sourceforge.net/regex_perf.html) and [here](http://www.boost.org/doc/libs/1_41_0/libs/regex/doc/gcc-performance.html). The text that we are searching through is the Project Gutenberg version of *The Adventures of Sherlock Holmes*, available for free as a [UTF-8 encoded text file](https://www.gutenberg.org/ebooks/1661). The regular expressions tested are as follows:

| Regex pattern                               | Meaning                                                                                 |
| ------------------------------------------- | --------------------------------------------------------------------------------------- |
| `Sherlock`                                  | The literal string, "Sherlock"                                                          |
| `^Sherlock`                                 | "Sherlock" at the beginning of a line                                                   |
| `Sherlock$`                                 | "Sherlock" at the end of a line                                                         |
| `a[^x]{20}b`                                | The letters "a" and "b", separated by 20 other characters that aren't "x"               |
| `Holmes|Watson`                             | Either of the strings "Holmes" or "Watson"                                              |
| `.{0,3}(Holmes|Watson)`                     | Zero to three characters, followed by either of the strings "Holmes" or "Watson"         |
| `[a-zA-Z]+ing`                              | Any word ending in "ing"                                                                |
| `^[a-zA-Z]{0,4}ing[^a-zA-Z]`                | Any four letters followed by "ing" and then a non-letter, at the beginning of a line    |
| `[a-zA-Z]+ing$`                             | Any word ending in "ing", at the end of a line                                          |
| `^[a-zA-Z ]{5,}$`                           | Lines consisting of five or more letters and spaces, only                               |
| `^.{16,20}$`                                | Lines of between 16 and 20 characters                                                   |
| `([a-f](.[d-m].){0,2}[h-n]){2}`             | Sequences of characters from certain sets (complex to explain!)                         |
| `([A-Za-z]olmes|[A-Za-z]atson)[^a-zA-Z]`    | A word ending in "olmes" or "atson", followed by a non-letter                           |
| `"[^"]{0,30}[?!\.]"`                        | A quoted string of between 0 and 30 characters, ending with a punctuation mark          |
| `Holmes.{10,60}Watson|Watson.{10,60}Holmes` | The names "Holmes" and "Watson" on the same line, separated by 10 to 60 other characters |

We used the `gregexpr` (from base R), `stri_locate_all_regex` (from `stringi`) and `ore.search` (from `ore`) functions to find all matches, considering both the whole text as one long string, and with each line as a separate string. In the former case, the multiline option was given where needed to ensure that `^` and `$` match the beginnings and ends of lines, rather than just the string as a whole. For `ore` we also consider the effect of precompiling the regular expression in each case. The `microbenchmark` package was used to run each regex on each library ten times, and calculate median and first and third quartile run-times to microsecond precision.

The full [test script](test.R) is available, if you'd like to run it locally. Just `source` the script, then call `run()` to run the benchmark, and `plot()` to plot the results. You will need the `microbenchmark` and `ggplot2` packages installed.

## Results

We start with the unvectorised case, where the search text is stored in a single string. The plot below shows median run-times, with the interquartile range indicated with black error-bars. (Click for a larger version.) The time axis is necessarily logarithmic, because performance varies widely between packages.

[![Unvectorised benchmark results](unvectorised_log.png)](unvectorised_log.png)

We see that base R performs extremely badly in this case, worse than `stringi` or `ore` by a large margin. On a non-logarithmic scale the run-times for the latter two packages are so small as to be invisible. `ore` does as well as `stringi` or better for all cases, with the marginal exception of `^.{16,20}$`, although precompiling each regular expression makes little difference when searching through a large document like this.

In the vectorised case base R with PCRE does somewhat better, but it is still consistently outperformed by the other two packages, sometimes by a lot. The results with and without log axes are shown below.

[![Vectorised benchmark results, log axis](vectorised_log.png)](vectorised_log.png)

[![Vectorised benchmark results, no log axis](vectorised_nolog.png)](vectorised_nolog.png)

In this case the relative performance of `ore` and `stringi` is more mixed. This may be partly because it is no longer necessary to use the multiline option in the latter, since each string is a line. Again, the pattern `^.{16,20}$` is amongst the worst cases for `ore`, while `stringi` is substantially slower for `.{0,3}(Holmes|Watson)`. The timings for `ore` are generally somewhat more variable.