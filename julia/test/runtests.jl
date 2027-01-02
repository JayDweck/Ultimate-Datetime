# Unit tests
using UltimateDatetime
using Test
using Dates
@testset "UltimateDatetime" begin
relTAI1 = TAIRelTicks(s=3,as=4)
tAI1 = TAITicks(s=5,as=10)
tAI2 = TAITicks(s=5,as=10)
tAI3 = TAITicks(s=3,as=4)
relTAI2 = TAIRelTicks(s=3,as=4,isneg=true)
@testset "TAITicks formatting function" begin
    @test string(TAITicks(gs=15,s=12,ns=3,as=100)) == "15000000012.000000003000000100"
end
@testset "TAIRelTicks formatting function" begin
    @test string(TAIRelTicks(gs=15,s=12,ns=3,as=100,isneg=true)) == "-15000000012.000000003000000100"
end
@testset "TAITicks comparison functions" begin
    @test tAI1 == tAI2
    @test !(tAI1 == tAI3)
    @test !(tAI1 != tAI2)
    @test tAI1 != tAI3
    @test tAI1 > tAI3
    @test !(tAI3 > tAI1)
    @test !(tAI1 > tAI2)
end
@testset "TAIRelTicks comparison functions" begin
    @test (relTAI1 == -relTAI2)
end
utc1 = UTCDatetime(y=2016,m=6,d=30)
utc2 = UTCDatetime(y=2017,m=6,d=30,h=5,min=4,s=3,ns=2,as=1)
creation = UTCDatetime(gy=-13,y=-826151188,m=12,d=25,h=12)
endOfTime = UTCDatetime(gy=99,y=999999999,m=12,d=31,h=23,min=59,s=59,ns=999999999,as=999999999)
rel1 = utc2 - utc1
rel2 = utc1 - utc2
rel3 = utc1 - utc1
rel4 = TAIRelDatetime(m=10,p=0,u=3)
rel5 = TAIRelDatetime(m=10,p=1,u=2)
rel6 = TAIRelDatetime(h=10,p=2,u=3)
rel7 = TAIRelDatetime(h=0)
rel8 = TAIRelDatetime(h=0,p=0,u=2)
rel9 = TAIRelDatetime(h=0,p=2,u=1)
@testset "UTCDatetime and TAIRelDatetime comparisons" begin
    @test !(utc2 == utc1)
    @test utc2 != utc1
    @test utc2 > utc1
    @test utc2 >= utc1
    @test !(utc2 < utc1)
    @test !(utc2 <= utc1)
    @test rel4 == rel5
    @test !(rel4 != rel5)
    @test rel1 == -rel2
    @test rel1 > rel4
    @test rel1 >= rel4
    @test !(rel1 < rel4)
    @test !(rel1 <= rel4)
end
@testset "TAIRelDatetime ratios and multiplication by uncertain float" begin
end
uCons = Array{UTCDatetime}(undef,34)
uConsNeg = Array{UTCDatetime}(undef,34)
uConsNeg2 = Array{UTCDatetime}(undef,34)
uConsUpperBound = Array{UTCDatetime}(undef,34)
uConsLowerBound = Array{UTCDatetime}(undef,34)
for ind = 1:34
    uCons[ind] =
        UTCDatetime(gy=46,y=123456789,m=10,d=30,h=5,min=14,s=20,ns=123456789,as=123456789,p=ind-19,u=2)
    uConsNeg[ind] =
        UTCDatetime(gy=-12,y=-999999999,m=10,d=30,h=5,min=14,s=20,ns=123456789,as=123456789,p=ind-19,u=2)
    uConsNeg2[ind] =
        UTCDatetime(gy=-12,y=-999999998,m=10,d=30,h=5,min=14,s=20,ns=123456789,as=123456789,p=ind-19,u=2)
    uConsUpperBound[ind] =
        UTCDatetime(gy=99,y=999999999,m=12,d=31,h=23,min=59,s=59,ns=999999999,as=999999999,p=ind-19,u=2)
    uConsLowerBound[ind] =
        UTCDatetime(gy=-13,y=-826151188,m=12,d=25,h=12,min=0,s=0,ns=0,as=0,p=ind-19,u=2)
end
@testset "UTCDatetime construction with truncation" begin
    @test string(uCons[1].tai) == "1891835860690257297.123456789123456789"
    @test string(uCons[2].tai) == "1891835860690257297.123456789123456780"
    @test string(uCons[3].tai) == "1891835860690257297.123456789123456700"
    @test string(uCons[4].tai) == "1891835860690257297.123456789123456000"
    @test string(uCons[5].tai) == "1891835860690257297.123456789123450000"
    @test string(uCons[6].tai) == "1891835860690257297.123456789123400000"
    @test string(uCons[7].tai) == "1891835860690257297.123456789123000000"
    @test string(uCons[8].tai) == "1891835860690257297.123456789120000000"
    @test string(uCons[9].tai) == "1891835860690257297.123456789100000000"
    @test string(uCons[10].tai) == "1891835860690257297.123456789000000000"
    @test string(uCons[11].tai) == "1891835860690257297.123456780000000000"
    @test string(uCons[12].tai) == "1891835860690257297.123456700000000000"
    @test string(uCons[13].tai) == "1891835860690257297.123456000000000000"
    @test string(uCons[14].tai) == "1891835860690257297.123450000000000000"
    @test string(uCons[15].tai) == "1891835860690257297.123400000000000000"
    @test string(uCons[16].tai) == "1891835860690257297.123000000000000000"
    @test string(uCons[17].tai) == "1891835860690257297.120000000000000000"
    @test string(uCons[18].tai) == "1891835860690257297.100000000000000000"
    @test string(uCons[19].tai) == "1891835860690257297.000000000000000000"
    @test string(uCons[20].tai) == "1891835860690257277.000000000000000000"
    @test string(uCons[21].tai) == "1891835860690256437.000000000000000000"
    @test string(uCons[22].tai) == "1891835860690238437.000000000000000000"
    @test string(uCons[23].tai) == "1891835860687732837.000000000000000000"
    @test uCons[24].month == 1
    @test uCons[25].year == 123456790
    @test uCons[26].year == 123456800
    @test uCons[27].year == 123457000
    @test uCons[28].year == 123460000
    @test uCons[29].year == 123500000
    @test uCons[30].year == 123000000
    @test uCons[31].year == 120000000
    @test uCons[32].year == 100000000
    @test uCons[33].year == 0
    @test uCons[33].gigayear == 46
    @test uCons[34].gigayear == 50
    @test string(uConsNeg[1].tai) == "26071348757102060.123456789123456789"
    @test string(uConsNeg[2].tai) == "26071348757102060.123456789123456780"
    @test string(uConsNeg[3].tai) == "26071348757102060.123456789123456700"
    @test string(uConsNeg[4].tai) == "26071348757102060.123456789123456000"
    @test string(uConsNeg[5].tai) == "26071348757102060.123456789123450000"
    @test string(uConsNeg[6].tai) == "26071348757102060.123456789123400000"
    @test string(uConsNeg[7].tai) == "26071348757102060.123456789123000000"
    @test string(uConsNeg[8].tai) == "26071348757102060.123456789120000000"
    @test string(uConsNeg[9].tai) == "26071348757102060.123456789100000000"
    @test string(uConsNeg[10].tai) == "26071348757102060.123456789000000000"
    @test string(uConsNeg[11].tai) == "26071348757102060.123456780000000000"
    @test string(uConsNeg[12].tai) == "26071348757102060.123456700000000000"
    @test string(uConsNeg[13].tai) == "26071348757102060.123456000000000000"
    @test string(uConsNeg[14].tai) == "26071348757102060.123450000000000000"
    @test string(uConsNeg[15].tai) == "26071348757102060.123400000000000000"
    @test string(uConsNeg[16].tai) == "26071348757102060.123000000000000000"
    @test string(uConsNeg[17].tai) == "26071348757102060.120000000000000000"
    @test string(uConsNeg[18].tai) == "26071348757102060.100000000000000000"
    @test string(uConsNeg[19].tai) == "26071348757102060.000000000000000000"
    @test string(uConsNeg[20].tai) == "26071348757102040.000000000000000000"
    @test string(uConsNeg[21].tai) == "26071348757101200.000000000000000000"
    @test string(uConsNeg[22].tai) == "26071348757083200.000000000000000000"
    @test string(uConsNeg[23].tai) == "26071348754577600.000000000000000000"
    @test uConsNeg[24].month == 1
    @test uConsNeg[25].year == -999999999
    @test uConsNeg[33].year == -999999999
    @test uConsNeg[33].gigayear == -12
    @test uConsNeg[34].gigayear == -9
    @test string(uConsNeg[26]) == "13,000,000,000 BCE ± 200 years UTC"
    @test uConsNeg2[24].year == -999999998
    @test uConsNeg2[25].year == -999999999
    @test string(uConsNeg2[24]) == "12,999,999,999 BCE ± 2 years UTC"
    @test string(uConsNeg2[25]) == "13,000,000,000 BCE ± 20 years UTC"
    @test string(uConsLowerBound[1].tai) == "0.000000000000000000"
    @test string(uConsLowerBound[10].tai) == "0.000000000000000000"
    @test string(uConsLowerBound[20].tai) == "0.000000000000000000"
    @test string(uConsLowerBound[21]) == "25-Dec-13,826,151,189 BCE 12h ± 2 hours UTC"
    @test string(uConsLowerBound[22]) == "26-Dec-13,826,151,189 BCE ± 2 days UTC"
    @test string(uConsLowerBound[23]) == "Jan-13,826,151,188 BCE ± 2 months UTC"
    @test 1 - uConsLowerBound[24].year == 826151188
    @test string(uConsLowerBound[24]) == "13,826,151,188 BCE ± 2 years UTC"
    @test 1 - uConsLowerBound[25].year == 826151180
    @test string(uConsLowerBound[25]) == "13,826,151,180 BCE ± 20 years UTC"
    @test 1 - uConsLowerBound[26].year == 826151100
    @test string(uConsLowerBound[26]) == "13,826,151,100 BCE ± 200 years UTC"
    @test 1 - uConsLowerBound[27].year == 826151000
    @test string(uConsLowerBound[27]) == "13,826,151,000 BCE ± 2 kiloyears UTC"
    @test 1 - uConsLowerBound[28].year == 826150000
    @test string(uConsLowerBound[28]) == "13,826,150,000 BCE ± 20 kiloyears UTC"
    @test 1 - uConsLowerBound[29].year == 826100000
    @test string(uConsLowerBound[29]) == "13,826,100,000 BCE ± 200 kiloyears UTC"
    @test 1 - uConsLowerBound[30].year == 826000000
    @test string(uConsLowerBound[30]) == "13,826,000,000 BCE ± 2 megayears UTC"
    @test 1 - uConsLowerBound[31].year == 820000000
    @test string(uConsLowerBound[31]) == "13,820,000,000 BCE ± 20 megayears UTC"
    @test 1 - uConsLowerBound[32].year == 800000000
    @test string(uConsLowerBound[32]) == "13,800,000,000 BCE ± 200 megayears UTC"
    @test 1 - uConsLowerBound[33].year == 1000000000
    @test string(uConsLowerBound[33]) == "13,000,000,000 BCE ± 2 gigayears UTC"
    @test 1 - uConsLowerBound[34].year == 1000000000
    @test string(uConsLowerBound[34]) == "10,000,000,000 BCE ± 20 gigayears UTC"
    @test uConsUpperBound[24].year == 999999999
    @test string(uConsUpperBound[24]) == "99,999,999,999 ± 2 years UTC"
    @test uConsUpperBound[25].year == 999999990
    @test string(uConsUpperBound[25]) == "99,999,999,990 ± 20 years UTC"
    @test uConsUpperBound[26].year == 999999900
    @test string(uConsUpperBound[26]) == "99,999,999,900 ± 200 years UTC"
    @test uConsUpperBound[27].year == 999999000
    @test string(uConsUpperBound[27]) == "99,999,999,000 ± 2 kiloyears UTC"
    @test uConsUpperBound[28].year == 999990000
    @test string(uConsUpperBound[28]) == "99,999,990,000 ± 20 kiloyears UTC"
    @test uConsUpperBound[29].year == 999900000
    @test string(uConsUpperBound[29]) == "99,999,900,000 ± 200 kiloyears UTC"
    @test uConsUpperBound[30].year == 999000000
    @test string(uConsUpperBound[30]) == "99,999,000,000 ± 2 megayears UTC"
    @test uConsUpperBound[31].year == 990000000
    @test string(uConsUpperBound[31]) == "99,990,000,000 ± 20 megayears UTC"
    @test uConsUpperBound[32].year == 900000000
    @test string(uConsUpperBound[32]) == "99,900,000,000 ± 200 megayears UTC"
    @test uConsUpperBound[33].year == 0
    @test string(uConsUpperBound[33]) == "99,000,000,000 ± 2 gigayears UTC"
    @test uConsUpperBound[34].year == 0
    @test string(uConsUpperBound[34]) == "90,000,000,000 ± 20 gigayears UTC"
end
@testset "UTCDatetime / TAIRelDatetime arithmetic" begin
    @test rel1 + rel2 == TAIRelDatetime(d=0)
    @test rel1 == TAIRelDatetime(d=365,h=5,m=4,s=4,ns=2,as=1)  # Test addition of the 12-31-2016 leap second
    @test utc2 + rel4 ==‴ UTCDatetime(y=2017,m=6,d=30,h=5,min=14,s=3,ns=2,as=1,p=0,u=3)
    @test utc2 + rel6 ==‴ UTCDatetime(y=2017,m=6,d=30,h=15,min=4,s=3,ns=2,as=1,p=2,u=3)
end
u1 = UncertainFloat64(0.;p=0.1,u=3.) # Zero with specified Precision and Uncertainty
u2 = UncertainFloat64(0.;p=0.02,u=3.) # Zero with specified Precision and Uncertainty
u3 = UncertainFloat64(0.;p=0.,u=0.)  # Zero with unspecified Precision and Uncertainty
u4 = UncertainFloat64(0.;p=1.e40,u=5.)  # Zero with large specified Precision and Uncertainty
u5 = UncertainFloat64(0.;p=1.e40,u=100.)  # Zero with large specified Precision and Uncertainty > 10
u6 = UncertainFloat64(0.;p=0.01,u=0.) # Zero with specified Precision, but unspecied Uncertainty
u7 = UncertainFloat64(1500.;p=-3.1, u=-2.4) # Negative precision and uncertainty
u8 = UncertainFloat64(-99999.;p=100.,u=1.) # Negative value with specified precision and uncertainty.  Requires value rounding.
u9 = UncertainFloat64(-99999.;p=1.,u=1.) # Negative value with specified precision and uncertainty
u10 = UncertainFloat64(-30.;p=100.,u=1.)  #Negative value with magnitude of precision > magnitude of value
u11 = UncertainFloat64(30.;p=10.,u=20.) # Magnitude of precision becomes greater than value after adjutment due to large uncertainty
u12 = UncertainFloat64(54.;p=.01, u=.01) # Uncertainty too small so adjusted
u13 = UncertainFloat64(1234567.0123456789) # 17 signficant digits specified
u14 = UncertainFloat64(0.12345678901234567) # 17 significant digits specified, value < 1
u15 = UncertainFloat64(12345678901234567.) # 17 significant digits specified, value > 1e16
u16 = UncertainFloat64(9007199254740992.;p=1.,u=0.) # Maximum guaranteed exact value
u17 = UncertainFloat64(9007199254740993.;p=1.,u=0.) # Maximum guaranteed exact value + 1, but represented as maximum exact value
u18 = UncertainFloat64(9007199254740994.;p=1.,u=0.) # Maximum guaranteed exact value + 2
u19 = UncertainFloat64(9999999999999999.;p=1.,u=0.) # Representation is 10000000000000000.
u20 = UncertainFloat64(1234567.0123456789; p=1.e7,u=1) # 17 significant digits, precision > value
u21 = UncertainFloat64(1234567.0123456789; p=1.e6,u=1)
u22 = UncertainFloat64(1234567.0123456789; p=1.e5,u=1)
u23 = UncertainFloat64(1234567.0123456789; p=1.e4,u=1)
u24 = UncertainFloat64(1234567.0123456789; p=1.e3,u=1)
u25 = UncertainFloat64(1234567.0123456789; p=1.e2,u=1)
u26 = UncertainFloat64(1234567.0123456789; p=1.e1,u=1)
u27 = UncertainFloat64(1234567.0123456789; p=1.e0,u=1)
u28 = UncertainFloat64(1234567.0123456789; p=1.e-1,u=1)
u29 = UncertainFloat64(1234567.0123456789; p=1.e-2,u=1)
u30 = UncertainFloat64(1234567.0123456789; p=1.e-3,u=1)
u31 = UncertainFloat64(1234567.0123456789; p=1.e-4,u=1)
u32 = UncertainFloat64(1234567.0123456789; p=1.e-5,u=1)
u33 = UncertainFloat64(1234567.0123456789; p=1.e-6,u=1)
u34 = UncertainFloat64(1234567.0123456789; p=1.e-7,u=1)
u35 = UncertainFloat64(1234567.0123456789; p=1.e-8,u=1)
u36 = UncertainFloat64(1234567.0123456789; p=1.e-9,u=1)
u37 = UncertainFloat64(1234567.0123456789; p=1.e-10,u=1) # 17 significant digits, precision constrained by minimum
u38 = UncertainFloat64(-1234567.0123456789; p=1.e-11,u=1) # 17 significant digits, precision constrained by minimum
u39 = UncertainFloat64(-0.12345678901234567; p=1.,u=2) # 17 significant digits, precision > value
u40 = UncertainFloat64(-0.12345678901234567; p=1.e-1,u=2)
u41 = UncertainFloat64(-0.12345678901234567; p=1.e-4,u=2)
u42 = UncertainFloat64(-0.12345678901234567; p=1.e-8,u=2)
u43 = UncertainFloat64(-0.12345678901234567; p=1.e-17,u=2)
u44 = UncertainFloat64(-0.12345678901234567)
u45 = UncertainFloat64(945.) # Exact value
u46 = UncertainFloat64(-945.) # Exact value
u47 = UncertainFloat64(945.1)
u48 = UncertainFloat64(-945.1)
u49 = UncertainFloat64(451.1)
u50 = UncertainFloat64(2000000000000000.) # Exact values
@testset "UncertainFloat64 validity checks and associated adjustments" begin
    @test string(u1) == "0.0 ± 0.3"
    @test string(u2) == "0.00 ± 0.06"
    @test string(u3) == "0"
    @test string(u4) == "0 x 10⁴⁰ ± 5 x 10⁴⁰"
    @test string(u5) == "0 x 10⁴² ± 1 x 10⁴²"
    @test string(u6) == "0.00 ± 0.005"
    @test string(u7) == "1,500.000 000 000 000 ± 0.000 000 000 000 3"
    @test string(u8) == "-100,000 ± 100"
    @test string(u9) == "-99,999 ± 1"
    @test string(u10) == "0 x 10² ± 100"
    @test string(u11) == "0 x 10² ± 200"
    @test string(u12) == "54.00 ± 0.005"
    @test string(u13) == "1,234,567.012 345 679 ± 0.000 000 000 2"
    @test string(u14) == "1.234 567 890 123 457 x 10⁻¹ ± 2 x 10⁻¹⁷"
    @test string(u15) == "1.234 567 890 123 457 x 10¹⁶ ± 2"
    @test string(u16) == "9,007,199,254,740,992"
    @test string(u17) == "9,007,199,254,740,992"
    @test string(u18) == "9,007,199,254,740,994 ± 0.5"
    @test string(u19) == "1.000 000 000 000 000 x 10¹⁶ ± 2"
    @test string(u20) == "0 x 10⁷ ± 10,000,000"
    @test string(u21) == "1,000,000 ± 1,000,000"
    @test string(u22) == "1,200,000 ± 100,000"
    @test string(u23) == "1,230,000 ± 10,000"
    @test string(u24) == "1,235,000 ± 1,000"
    @test string(u25) == "1,234,600 ± 100"
    @test string(u26) == "1,234,570 ± 10"
    @test string(u27) == "1,234,567 ± 1"
    @test string(u28) == "1,234,567.0 ± 0.1"
    @test string(u29) == "1,234,567.01 ± 0.01"
    @test string(u30) == "1,234,567.012 ± 0.001"
    @test string(u31) == "1,234,567.012 3 ± 0.000 1"
    @test string(u32) == "1,234,567.012 35 ± 0.000 01"
    @test string(u33) == "1,234,567.012 346 ± 0.000 001"
    @test string(u34) == "1,234,567.012 345 7 ± 0.000 000 1"
    @test string(u35) == "1,234,567.012 345 68 ± 0.000 000 01"
    @test string(u36) == "1,234,567.012 345 679 ± 0.000 000 001"
    @test string(u37) == "1,234,567.012 345 679 ± 0.000 000 000 2"
    @test string(u38) == "-1,234,567.012 345 679 ± 0.000 000 000 2"
    @test string(u39) == "0 ± 2"
    @test string(u40) == "-0.1 ± 0.2"
    @test string(u41) == "-0.123 5 ± 0.000 2"
    @test string(u42) == "-0.123 456 79 ± 0.000 000 02"
    @test string(u43) == "-1.234 567 890 123 457 x 10⁻¹ ± 2 x 10⁻¹⁷"
    @test string(u44) == "-1.234 567 890 123 457 x 10⁻¹ ± 2 x 10⁻¹⁷"
    @test string(u45) == "945"
    @test string(u46) == "-945"
    @test string(u47) == "945.100 000 000 000 0 ± 0.000 000 000 000 2"
    @test string(u48) == "-945.100 000 000 000 0 ± 0.000 000 000 000 2"
    @test string(u49) == "451.100 000 000 000 0 ± 0.000 000 000 000 09"
end
@testset "UncertainFloat64 comparison functions" begin
    @test !(u43 == u44) # Midpoint values are equal, uncertainties are not zero, so false
    @test u43 != u44 # May not be equal
    @test u43 ==′ u44  # Midpoint values are equal
    @test !(u43 !=′ u44) # Midpoint values are equal, so false
    @test u43 ==″ u44 # Can be equal
    @test !(u43 !=″ u44) # Cannot be equal - false
    @test u43 ==‴ u44 # Midpoint valnes and uncertaities are equal
    @test !(u43 !=‴ u44) # Midpoint values and uncertainties are equal, so false
    @test !(u43 > u44) # Must be greater - false
    @test u43 <=″ u44 # May be less than or equal
    @test !(u43 >′ u44) # Has greater midpoint - false
    @test u43 <=′ u44 # Has less than or equal midoint
    @test u43 >″ u44 # Can be greater or equal
    @test !(u43 <= u44) # Is always less than or equal - false
    @test !(u43 >= u44) # Is always greater than or equal - false
    @test u43 <″ u44 # Can be less than or equal
    @test u43 >=′ u44 # Midpoint is greater than or equal
    @test !(u43 <′ u44) # Midpoint is less - false
    @test u43 >=″ u44 # Can be greater than or equal
    @test !(u43 < u44) # Must be less - false
end
@testset "UncertainFloat64 arithmetic" begin
# Multiply 2 exact numbers where the product is in range
    @test string(u45*u46) == "-893,025"
# Multiply 2 exact numbers where the product is not in range
    @test string(u50*u46) == "-1.890 000 000 000 000 x 10¹⁸ ± 400"
# Multiply an exact number by an uncertain number
    @test string(u22*u45) == "1,130,000,000 ± 90,000,000"
# Multiply 2, positive non-zero uncertain numbers
# Multiply 2, negative non-zero uncertain numbers
# Multiply a positive, non-zero uncertain number by a negative, non-zero uncertain number
# Multiply a zero uncertain number by a positive, non-zero uncertain number
# Multiply a positive, non-zero uncertain number by a zero uncertain number
# Multiply a zero uncertain number by a negative, non-zero uncertain number
# Multiply a negative, non-zero uncertain number by a zero uncertain number
# Multiply 2 zero uncertain numbers
# Divide 2 numbers where the denominator is zero
# Divide 2 exact numbers where the result is an exact number
# Divide 2 exact numbers where the result is not an exact number
# Divide an exact number by an uncertain number
# Divide an uncertain zero  by an exact number
# Divide an uncertain non-zero number by an exact number
# Divide an uncertain number by an uncertain number
# Divide an uncertain zero by an uncertain number
end
@testset "DateCoords calendar conversions" begin
    # Last UTC Gregorian date, UTC time zone
    @test DateCoords(12,31,999999999;gy=99) == asGregorian(asJulian(DateCoords(12,31,999999999;gy=99)))
    # Last UTC Gregorian date, any time zone
    @test DateCoords(1,1,0;gy=100) == asGregorian(asJulian(DateCoords(1,1,0;gy=100)))
    # BCE period, gigayear == 0, year > -1600, after January 10th
    @test DateCoords(4,15,-1520) == asGregorian(asJulian(DateCoords(4,15,-1520)))
    # BCE period, gigayear == 0, year > -1600, before January 10th
    @test DateCoords(1,5,-1520) == asGregorian(asJulian(DateCoords(1,5,-1520)))
    # BCE period, gigayear < 0, year < -1600, after January 10th
    @test DateCoords(4,15,-3000000; gy=-4) == asGregorian(asJulian(DateCoords(4,15,-3000000; gy=-4)))
    # BCE period, gigayear < 0, year < -1600, before January 10th
    @test DateCoords(1,1,-3000000; gy=-4) == asGregorian(asJulian(DateCoords(1,1,-3000000; gy=-4)))
    # CE Period, gigayear == 0, year < 1600, after January 10th
    @test DateCoords(4,15,1321) == asGregorian(asJulian(DateCoords(4,15,1321)))
    # CE Period, gigayear == 0, year < 1600, before January 10th
    @test DateCoords(1,5,1321) == asGregorian(asJulian(DateCoords(1,5,1321)))
    # CE Period, gigayear > 0, year > 1600, after January 10th
    @test DateCoords(4,15,3000000; gy=92) == asGregorian(asJulian(DateCoords(4,15,3000000; gy=92)))
    # CE Period, gigayear > 0, year > 1600, before January 10th
    @test DateCoords(1,1,3000000; gy=92) == asGregorian(asJulian(DateCoords(1,1,3000000; gy=92)))
    # From Swedish to Julian and back during the Swedish period
    @test DateCoords(9,10,1710; cal=2) == asCalendar(asCalendar(DateCoords(9,10,1710; cal=2), 1), 2)
    # From Gregorian to Julian and back during the transition period
    @test DateCoords(1,1,1912) == asCalendar(asCalendar(DateCoords(1,1,1912), 1), 0)
    # From a calendar where a date is a Julian date to one where it is a Gregorian date and back
    @test DateCoords(5,10,3013;cal=30200908) == asCalendar(asCalendar(DateCoords(5,10,3013;cal=30200908),
     19240308), 30200908)
    # From a calendar where a date is a Gregorian date to one where it is a Julian date and back
    @test DateCoords(1,1,1927;cal=19240228) == asCalendar(asCalendar(DateCoords(1,1,1927;cal=19240228),
      20140301), 19240228)
end
uoffus1 = UTCOffset()
uoffsw2 = UTCOffset(d=1,typ="s-w")
uoffuw3 = UTCOffset(d=1,h=10,typ="u-w")
uoffnp14 = UTCOffset(d=1,h=8,m=47,typ="sp1")
uoffsu5 = UTCOffset(d=1,h=8,m=42,s=35,typ="s-u")
uoffws6 = UTCOffset(d=1,h=8,m=14,s=22,hnd=15,typ="w-s")
uoffwu7 = UTCOffset(isneg=1,typ="w-u")
uoffus8 = UTCOffset(isneg=1,d=1,typ="u-s")
uoffsw9 = UTCOffset(isneg=1,h=4,m=2,typ="s-w")
uoffuw10 = UTCOffset(isneg=1,s=3,hnd=55,typ="u-w")
uoffus11 = UTCOffset(h=1,m=30,s=40,hnd=60,typ="u-s")
uoffsw12 = UTCOffset(h=23,m=35,s=30,hnd=50,typ="s-w")
uoffuw13 = UTCOffset(d=1,h=1,m=6,s=11,hnd=10,typ="u-w")
uoffnm114 = UTCOffset(h=3,hnd=4,typ="sm1")
uoffnp115 = UTCOffset(isneg=1,h=3,hnd=4,typ="sp1")
uoffsu16 = UTCOffset(isneg=1,h=2,typ="s-u")
uoffnp117 = UTCOffset(isneg=1,m=29,s=19,hnd=40,typ="sp1")
uoffwu18 = UTCOffset(isneg=1,h=1,m=2,typ="w-u")
uoffnp119 = UTCOffset(isneg=1,h=1,m=2,s=3,hnd=55,typ="wp1")
uoffnp120 = UTCOffset(isneg=1,m=24,s=29,hnd=50,typ="sp1")
@testset "UTCOffset formatting" begin
    @test string(uoffus1) == "00:00 u-s"
    @test string(uoffsw2) == "1d 00:00 s-w"
    @test string(uoffuw3) == "1d 10:00 u-w"
    @test string(uoffnp14) == "1d 08:47 sp1"
    @test string(uoffsu5) == "1d 08:42:35 s-u"
    @test string(uoffws6) == "1d 08:14:22.15 w-s"
    @test string(uoffwu7) == "00:00 w-u"
    @test string(uoffus8) == "-1d 00:00 u-s"
    @test string(uoffsw9) == "-04:02 s-w"
    @test string(uoffuw10) == "-00:00:03.55 u-w"
    @test string(uoffnm114) == "03:00:00.04 sm1"
end
@testset "UTCOffset comparisons and operations" begin
    @test uoffuw13 == uoffus11 + uoffsw12
    @test uoffuw13 == uoffsw12 + uoffus11
    @test uoffuw13 - uoffus11 == uoffsw12
    @test uoffuw13 - uoffsw12 == uoffus11
    @test uoffuw3 > uoffsw2
    @test uoffsw2 < uoffuw3
    @test uoffuw3 >= uoffsw2
    @test uoffsw2 <= uoffuw3
    @test_throws DatetimeError uoffsw2 + uoffsw2
    @test uoffnm114 == -uoffnp115
    @test uoffnp115 == -uoffnm114
    @test uoffus11 + uoffsu16 == uoffnp117
    @test uoffsu16 + uoffus11 == uoffnp117
    @test uoffuw10 + uoffwu18 == uoffnp119
    @test uoffwu18 + uoffuw10 == uoffnp119
    @test uoffsw12 - uoffsw2 == uoffnp120
    @test uoffsw2 - uoffsw12 == -uoffnp120
end
@testset "UTCOffset absolute value and offsetting CalCoords" begin
    @test abs(uoffsw9) == UTCOffset(h=4,m=2,typ="s-w")
    @test abs(uoffsu5) == uoffsu5
    @test abs(-3) == 3
    @test string(CalCoords(12,31,2018,h=23,min=30) + UTCOffset(h=1,typ="u-s")) ==
    "01-Jan-2019 00:30:00.000000000 000000000"
    @test string(CalCoords(1,1,2019,h=0,min=30) + UTCOffset(isneg=1,h=5,typ="u-w")) ==
    "31-Dec-2018 19:30:00.000000000 000000000"
    @test_throws DatetimeError CalCoords(1,1,2019) + UTCOffset(h=1,typ="sp1")
end
@testset "CalCoords formatting" begin
    @test string(CalCoords(3,15,2018)) == "15-Mar-2018 00:00:00.000000000 000000000"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321)) ==
    "15-Mar-2018 05:04:03.123456789 987654321"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321)) ==
    "15-Mar-2018 05:04:03.123456789 987654321"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321)) ==
    "15-Mar-2018 05:04:03.123456789 987654321"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=18540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=20540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Julian"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=20540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Julian"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=20540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Julian"
    @test string(CalCoords(3,15,1708,h=5,min=4,s=3,ns=123456789,as=987654321,cal=2)) ==
    "15-Mar-1708 05:04:03.123456789 987654321 Swedish"
    @test string(CalCoords(3,15,1708,h=5,min=4,s=3,ns=123456789,as=987654321,cal=2)) ==
    "15-Mar-1708 05:04:03.123456789 987654321 Swedish"
end
@testset "showDatetime formatting" begin
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=1,
    cal=20540302,tz="America/New York",bora = 0) ==
    "15-Mar-2018 05:04:03.123456789 987654321 America/New York Standard Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=1,
    cal=20540302,tz="America/New York",bora = 1) ==
    "15-Mar-2018 05:04:03.123456789 987654321 America/New York Standard (-) Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=1,
    cal=20540302,tz="America/New York",bora = 2) ==
    "15-Mar-2018 05:04:03.123456789 987654321 America/New York Standard (+) Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=0,
    cal=20540302,tz="America/New York",bora = 2) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Universal Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=0,
    cal=20540302,tz="America/New York",bora = 1) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Universal Julian"
end
#LocalCalCoordsDT contruction, formatting and translation
# Wall time during daylight savings time during the last period of a time zone,
#   extra digit provided for ns, unnecessary ba specification
lccdt1 = LocalCalCoordsDT(5,29,2018,"America/New_York",2,h=5,min=10,s=20,ns=253000000,ba=2)
# Universal time within the first leap second
lccdt2 = LocalCalCoordsDT(6,30,1972,"America/New_York",0,h=23,min=59,s=60,ns=500000000)
# Wall time within the first leap second
lccdt3 = LocalCalCoordsDT(6,30,1972,"America/New_York",2,h=19,min=59,s=60,ns=500000000)
# Standard time within the first leap second
lccdt4 = LocalCalCoordsDT(6,30,1972,"America/New_York",1,h=18,min=59,s=60,ns=500000000)
# Wall time that is ambiguous in wall frame of reference, but not standard frame of reference
lccdt5 = LocalCalCoordsDT(11,4,2018,"America/Boise",2,h=1,min=15,ba='b')
# Standard tiem that is ambiguous in standard frame of reference, but not wall frame of reference
lccdt6 = LocalCalCoordsDT(3,31,1991,"Europe/Moscow",2,h=2,min=15)
lccdt6a = LocalCalCoordsDT(3,31,1991,"Europe/Moscow",1,h=1,min=15,ba='b')
# Wall time that is ambiguous in wall and standard frames of reference
lccdt7 = LocalCalCoordsDT(9,19,1941,"Europe/Kyiv",2,h=23,min=30,ba='a')
@testset "LocalCalCoordsDT translation" begin
    @test string(lccdt1) == "29-May-2018 05:10:20.25 America/New_York"
    # Translate wall time to universal time
    @test string(translate(lccdt1;f=0)) ==
        "29-May-2018 09:10:20.25 UTC"
    # Translate wall time to standard time
    @test string(translate(lccdt1;f=1)) ==
        "29-May-2018 04:10:20.25 America/New_York Standard"
    @test string(lccdt5) == "04-Nov-2018 01:15:00.00 America/Boise (-)"
    # Translate ambiguous wall time to unambiguous standard time
    @test string(translate(lccdt5;f=1)) ==
        "04-Nov-2018 00:15:00.00 America/Boise Standard"
    # Translate unambiguous wall time to ambiguous standard time
    @test string(translate(lccdt6;f=1)) ==
        "31-Mar-1991 01:15:00.00 Europe/Moscow Standard (+)"
    # Translate ambiguous standard time to unambiguous wall time
    @test string(translate(lccdt6a,f=2)) ==
        "31-Mar-1991 01:15:00.00 Europe/Moscow"
    # Translate ambiguous wall time to ambiguous standard time
    @test string(translate(lccdt7;f=1)) ==
        "19-Sep-1941 22:30:00.00 Europe/Kyiv Standard (+)"
end
# LocalDatetime
ldt1 = LocalDatetime(7,4,2018,"America/New_York",h=12,min=30,s=15,ns=250000000,p=-2,u=5)
ldt2 = translate(ldt1,tz="Asia/Tokyo")
ldt3 = LocalDatetime(7,4,2018,"America/New_York",p=3,u=1)
ldt4 = LocalDatetime(5,1,2018,"Europe/Paris",p=4,u=1)
ldt5 = LocalDatetime(11,4,2018,"America/New_York",h=1,min=30,ba='b')
ldt6 = LocalDatetime(11,4,2018,"America/New_York",h=1,min=30,ba='a')
@testset "LocalDatetime construction, conversion and formatting" begin
    @test sizeof(LocalDatetime) == 48
    @test string(ldt1) == "04-Jul-2018 12:30:15.25 ± 50 milliseconds America/New_York"
    @test string(ldt2) == "05-Jul-2018 01:30:15.25 ± 50 milliseconds Asia/Tokyo"
    @test string(translate(ldt1,f=1)) == "04-Jul-2018 11:30:15.25 ± 50 milliseconds America/New_York Standard"
    @test string(translate(ldt2,tz="US/Eastern")) == string(ldt1)
    @test string(UTCDatetime(ldt1)) == "04-Jul-2018 16:30:15.25 ± 50 milliseconds UTC"
    @test string(LocalDatetime(UTCDatetime(ldt1),"America/New_York")) == string(ldt1)
    @test string(LocalCalCoordsDT(ldt1)) == "04-Jul-2018 12:30:15.25 America/New_York"
    @test string(LocalDatetime(LocalCalCoordsDT(ldt1),p=-2,u=5)) == string(ldt1)
    @test timeZoneName(ldt2) == "Asia/Tokyo"
    @test string(ldt3) == "04-Jul-2018 ± 1 day America/New_York"
    @test string(ldt6) == "04-Nov-2018 01:30:00.000000000 000000000 America/New_York (+)"
    @test_throws DatetimeError LocalDatetime(7,4,2018,"Not/A_Zone")
    @test_throws DatetimeError LocalDatetime(3,11,2018,"America/New_York",h=2,min=30)
end
@testset "LocalDatetime comparisons" begin
    @test LocalDatetime(7,4,2018,"America/New_York",h=12) == LocalDatetime(7,5,2018,"Asia/Tokyo",h=1)
    @test ldt5 < ldt6
    @test ldt5 != ldt6
    @test !(ldt1 == ldt2) # The same instant, but uncertain
    @test ldt1 ==′ ldt2
    @test ldt1 ==″ ldt2
    @test ldt1 ==‴ ldt2
    @test ldt3 ==″ ldt1 # The day includes the time
    @test !(ldt3 < ldt1)
    @test ldt3 <″ ldt1
    @test ldt4 ==″ LocalDatetime(5,20,2018,"Europe/Paris",p=3,u=1)
    @test ldt4 < ldt3
    @test UTCDatetime(y=2018,m=5,d=1,p=4,u=1) ==″ UTCDatetime(y=2018,m=5,d=20,p=3,u=1)
end
@testset "LocalDatetime arithmetic" begin
    @test ldt6 - ldt5 == TAIRelDatetime(h=1)
    @test string(LocalDatetime(3,10,2018,"America/New_York",h=12,p=1,u=1) + TAIRelDatetime(d=1)) ==
        "11-Mar-2018 13:00 ± 1 minute America/New_York"
    @test LocalDatetime(3,11,2018,"America/New_York",h=12) - TAIRelDatetime(h=23) == LocalDatetime(3,10,2018,"America/New_York",h=12)
    @test TAIRelDatetime(h=1) + ldt5 == ldt6
    @test LocalDatetime(1,1,2017,"Europe/London") - LocalDatetime(12,31,2016,"Europe/London") == TAIRelDatetime(d=1,s=1) # Leap second
end
@testset "RelCalCoords arithmetic" begin
    month = RelCalCoords(m=1)
    @test sizeof(RelCalCoords) == 32
    @test string(RelCalCoords(y=1,m=14,d=3,h=25,s=1,ns=500000000,isneg=true,p=1,u=5)) == "-2 years 2 months 4 days 1h 1.5s ± 5 minutes"
    @test_throws DatetimeError RelCalCoords(m=1,p=4,u=40)
    @test CalCoords(12,15,2019,h=10) + month == CalCoords(1,15,2020,h=10)
    @test month + CalCoords(12,15,2019,h=10) == CalCoords(1,15,2020,h=10)
    @test CalCoords(1,31,2019) + month == CalCoords(2,28,2019)
    @test CalCoords(1,31,2020) + month == CalCoords(2,29,2020)
    @test CalCoords(1,31,2019) + RelCalCoords(m=1,eom=NDONM) == CalCoords(3,3,2019)
    @test CalCoords(5,31,2019) - RelCalCoords(m=1,eom=NDONM) == CalCoords(5,1,2019)
    @test_throws DatetimeError CalCoords(1,31,2019) + RelCalCoords(m=1,eom=EOMError)
    @test_throws DatetimeError RelCalCoords(m=1,eom=3)
    @test string(RelCalCoords(m=1,eom=NDONM)) == "1 month NDONM"
    @test string(LocalDatetime(1,31,2019,"America/New_York",h=12,p=1,u=5) + month) == "28-Feb-2019 12:00 ± 5 minutes America/New_York"
    @test CalCoords(2,29,1964) + RelCalCoords(y=1,m=1) == CalCoords(3,29,1965)
    @test CalCoords(3,31,2019) - RelCalCoords(m=1,d=3) == CalCoords(2,28,2019)
    @test CalCoords(7,23,2019,h=9) - CalCoords(7,4,1776,h=12) === RelCalCoords(y=243,d=18,h=21)
    @test CalCoords(7,4,1776,h=12) - CalCoords(7,23,2019,h=9) === -RelCalCoords(y=243,d=18,h=21)
    @test UTCDatetime(y=2016,m=12,d=31,h=12) + RelCalCoords(d=1) == UTCDatetime(y=2017,m=1,d=1,h=12) # Leap second
    @test string(LocalDatetime(10,4,2018,"America/New_York",h=12,p=1,u=5) + month) == "04-Nov-2018 12:00 ± 5 minutes America/New_York"
    @test_throws DatetimeError LocalDatetime(2,11,2018,"America/New_York",h=2,min=30) + month
    @test LocalCalCoordsDT(10,4,2018,"America/New_York",2,h=12) + month == LocalCalCoordsDT(11,4,2018,"America/New_York",2,h=12)
    @test LocalDatetime(11,4,2018,"America/New_York",h=12) - month == LocalDatetime(10,4,2018,"America/New_York",h=12)
end
@testset "UTC from 1961 through 1971" begin
    # A jump of 0.1 second
    @test string(UTCDatetime(y=1964,m=4,d=1,p=-9) - UTCDatetime(y=1964,m=3,d=31,h=23,min=59,s=59,p=-9)) == "1.100000015s ± 1 nanosecond TAI"
    # The backward jump on 1 Aug 1961
    before = UTCDatetime(y=1961,m=7,d=31,h=23,min=59,s=59,ns=970000000)
    after = UTCDatetime(y=1961,m=8,d=1,ns=20000000)
    @test before.tai < after.tai + TAIRelTicks(ns=1)
    @test after.tai < before.tai + TAIRelTicks(ns=1) # The same TAI time, to within a nanosecond
    @test before < after
    @test before != after
    @test UltimateDatetime.getNano(before) == 970000000
    @test UltimateDatetime.getNano(after) == 20000000
    @test before + (after - before) == after
end
# Simulate a LocalDatetime that was saved before the time zones changed, by changing the ticks but not the local time
withTicksOf(x, y) = LocalDatetime((f == :tai ? y.tai : getfield(x, f) for f in fieldnames(LocalDatetime))...)
@testset "Adjustment of saved LocalDatetimes" begin
    keepLocal = LocalDatetime(7,4,2030,"America/New_York",h=12,p=1,u=5)
    keepInstant = LocalDatetime(7,4,2030,"America/New_York",h=12,p=1,u=5,fa=2)
    @test adjust(keepLocal) === keepLocal
    @test adjust(withTicksOf(keepLocal, keepLocal + TAIRelDatetime(h=1))) === keepLocal
    @test string(adjust(withTicksOf(keepInstant, keepInstant + TAIRelDatetime(h=1)))) ==
        "04-Jul-2030 13:00 ± 5 minutes America/New_York"
    # UTCDatetimes, simulating an additional leap second
    utcSaved(x, y, f) = UTCDatetime((n == :tai ? y.tai : n == :futureAdjust ? f : getfield(x, n) for n in fieldnames(UTCDatetime))...)
    utc = UTCDatetime(y=2030,m=7,d=4,p=0,u=1)
    @test adjust(utc) === utc
    @test adjust(utcSaved(utc, utc - TAIRelDatetime(s=1), 0x01)) === utc
    @test string(adjust(utcSaved(utc, utc - TAIRelDatetime(s=1), 0x02))) == string(UTCDatetime(y=2030,m=7,d=3,h=23,min=59,s=59,p=0,u=1))
    # A LocalDatetime can be saved in a file
    io = IOBuffer()
    write(io, Ref(keepLocal))
    @test position(io) == 48
    seekstart(io)
    @test adjust(read!(io, Ref{LocalDatetime}())[]) === keepLocal
end
@testset "Edge cases" begin
    hour = TAIRelDatetime(h=1)
    @test -3 * hour == -(3 * hour)
    @test hour * -3 == TAIRelDatetime(h=3,isneg=true)
    @test_throws DatetimeError 2 * TAIRelDatetime(gd=41000)
    # Weekday rules
    @test DateCoords(2019,11,4,4) == DateCoords(11,28,2019) # The fourth Thursday in November
    @test_throws DatetimeError DateCoords(2019,11,5,1) # There is no fifth Monday
    @test_throws DatetimeError CalCoords(2019,11,5,1)
    # Without an uncertainty, a value with a precision is the whole unit
    day = LocalDatetime(7,4,2019,"Asia/Tokyo",p=3)
    @test string(day) == "04-Jul-2019 Asia/Tokyo"
    july23 = UTCDatetime(y=2019,m=7,d=23,p=3)
    @test july23 ==″ UTCDatetime(y=2019,m=7,d=23,h=15)
    @test !(july23 ==″ UTCDatetime(y=2019,m=7,d=22,h=15))
    @test string(july23 + TAIRelDatetime(h=1)) == "23-Jul-2019 13h ± 12 hours UTC"
    @test string(july23 + TAIRelDatetime(d=1)) == "24-Jul-2019 UTC"
    @test utcOffset(LocalDatetime(7,23,2019,"America/New_York",h=22)) == TAIRelDatetime(h=4,isneg=true)
    @test string(calendarDifference(UTCDatetime(y=2020,m=3,d=15,p=3,u=2), UTCDatetime(y=2019,m=1,d=10,p=3,u=1))) == "1 year 2 months 5 days ± 3 days"
    @test !(day == day)
    @test day ==‴ day
    @test string(UTCDatetime(UTCDatetime(y=2019).tai,p=1)) == "01-Jan-2019 00:00 UTC"
    # Results outside the range of dates
    @test_throws DatetimeError UTCDatetime(gy=99,y=999999999,m=12,d=31) + TAIRelDatetime(d=1)
    @test_throws DatetimeError creation - hour
    @test_throws DatetimeError LocalDatetime(creation,"UTC") - hour
    # A fraction specifies the entire length
    @test_throws ArgumentError TAIRelDatetime(d=1,splusfrac=2.5)
    @test_throws ArgumentError TAIRelDatetime(h=1,splusfrac=2.5)
    @test TAIRelDatetime(splusfrac=2.5,isneg=true) == TAIRelDatetime(splusfrac=-2.5)
    @test UncertainFloat64(1.5).value == 1.5
end
@testset "Errors" begin
    message(f) = try f(); "" catch e; sprint(showerror, e) end
    @test message(() -> DateCoords(13, 1, 2019)) == "InvalidDatetimeError: Month is invalid"
    @test message(() -> LocalDatetime(3,10,2019,"America/New_York",h=2,min=30)) ==
        "SkippedTimeError: The clocks went forward and skipped this local time"
    @test_throws RepeatedTimeError LocalDatetime(11,3,2019,"America/New_York",h=1,min=30)
    @test_throws DateRangeError UTCDatetime(gy=-13,y=-826151188,m=12,d=25,h=12) - TAIRelDatetime(h=1)
    @test occursin("largest uncertainty", message(() -> UTCDatetime(y=2019,p=1,u=60)))
    @test_throws InvalidDatetimeError LocalDatetime(7,23,2019,"Nowhere")
    # The compiler knows the type of each result, which makes calculations faster
    @test Base.return_types(UTCDatetime, (TAITicks,)) == [UTCDatetime]
    @test Base.return_types(+, (LocalDatetime, TAIRelDatetime)) == [LocalDatetime]
end
@testset "Long names" begin
    short = LocalDatetime(7,23,2019,"America/New_York",h=10,min=5,p=1,u=3)
    @test LocalDatetime(7,23,2019,"America/New_York",hour=10,minute=5,precision=:minute,uncertainty=3) === short
    @test UTCDatetime(year=-4_540_000_000,precision=12,uncertainty=5) === UTCDatetime(gy=-4,y=-540_000_000,p=12,u=5)
    @test TAIRelDatetime(hours=36,seconds=-1) === TAIRelDatetime(d=1,h=11,m=59,s=59)
    @test TAIRelDatetime(hours=-36) === TAIRelDatetime(d=1,h=12,isneg=true)
    @test RelCalCoords(months=14,endOfMonth=NDONM) === RelCalCoords(y=1,m=2,eom=NDONM)
    @test RelCalCoords(months=-1) === RelCalCoords(m=1,isneg=true)
    @test_throws ArgumentError RelCalCoords(months=1,days=-1)
    @test_throws ArgumentError UTCDatetime(year=2019,precision=:fortnight)
    @test_throws InvalidDatetimeError UTCDatetime(year=2019,month=300)
    @test string(DateCoords(9,2,1752,calendar=:britain)) == "02-Sep-1752 Julian"
    @test asCalendar(DateCoords(9,2,1752,calendar=:britain),:gregorian) == DateCoords(9,13,1752)
end
@testset "Order and equality" begin
    at(min, p=1, u=5) = UTCDatetime(y=2019,m=7,d=23,h=10,min=min,p=p,u=u)
    times = [at(18), at(10), at(14, 99, 0), at(10, 1, 9)]
    @test !(times[1] < times[2]) && !(times[2] < times[1]) # They overlap, and these mean "must be"
    @test all(sort(times) .=== [times[4], times[2], times[3], times[1]])
    @test sort(times)[end] === at(18) && maximum(times) === at(18)
    @test isequal(at(18), at(18)) && !(at(18) == at(18))
    @test length(unique([at(18), at(18), at(10)])) == 2
    @test Dict(at(18) => "b")[at(18)] == "b"
    zones = [LocalDatetime(7,23,2019,"Europe/London",h=15), LocalDatetime(7,23,2019,"America/New_York",h=10)]
    @test length(Set(zones)) == 1
    @test length(Set([DateCoords(9,2,1752,cal=1), DateCoords(9,13,1752)])) == 1
    @test sort([TAIRelDatetime(h=2), TAIRelDatetime(h=-1)])[1] === TAIRelDatetime(h=-1)
    @test sum([TAIRelDatetime(h=20), TAIRelDatetime(h=20)]) === TAIRelDatetime(d=1,h=16)
    @test abs(TAIRelDatetime(h=-1)) === TAIRelDatetime(h=1)
    @test totalSeconds(TAIRelDatetime(h=1,ns=5*10^8)) == 3600.5
    @test uncertaintySeconds(at(10)) == 300
end
@testset "Ranges" begin
    start = LocalDatetime(1,31,2019,"America/New_York",h=12)
    months = start:RelCalCoords(months=1):LocalDatetime(12,31,2019,"America/New_York",h=12)
    @test length(months) == 12
    @test Dates.day.(months) == [31,28,31,30,31,30,31,31,30,31,30,31]
    hours = UTCDatetime(y=2016,m=12,d=31,h=22):TAIRelDatetime(h=1):UTCDatetime(y=2017,m=1,d=1,h=1)
    @test length(hours) == 4 # The leap second makes the last one 00:59:59, and the next is after the end
    @test string(hours[end]) == "01-Jan-2017 00:59:59.000000000 000000000 UTC"
    @test length(hours[1]:TAIRelDatetime(h=-1):hours[end]) == 0
    @test length(hours[end]:TAIRelDatetime(h=-1):hours[1]) == 4
    last = UTCDatetime(gy=99,y=999999999,m=12,d=30)
    @test length(last:TAIRelDatetime(d=1):last + TAIRelDatetime(d=1)) == 2
    @test_throws ArgumentError start:start
    @test_throws ArgumentError start:TAIRelDatetime():start
    @test_throws BoundsError hours[5]
end
@testset "Text, clock changes and versions" begin
    day = UTCDatetime(y=2019,m=3,d=4,p=:day)
    for form in ("20190304", "2019-03-04", "4 March 2019", "03/04/2019", "04.03.2019", string(day), isoString(day))
        @test UTCDatetime(form) === day
    end
    @test UTCDatetime("03.04.2019").month == 4
    @test string(UTCDatetime("2019-07-23T10:00-04:00 ± 5 minutes")) == "23-Jul-2019 14:00 ± 5 minutes UTC"
    t = LocalDatetime(11,4,2018,"America/New_York",h=1,min=30,ba=2,p=:minute,u=-30)
    @test LocalDatetime(string(t)) === t
    @test isoString(t) == "2018-11-04T01:30-05:00" && UTCDatetime(LocalDatetime(isoString(t), "America/New_York")).hour == 6
    for bad in ("", "03/04/19", "20190304\0", "é", "2019-03-04 10:00 10:00")
        @test try UTCDatetime(bad); false catch e; e isa InvalidDatetimeError && e.code == 0x0003 end
    end
    @test_throws InvalidDatetimeError LocalDatetime("20190304")
    @test_throws InvalidDatetimeError UTCDatetime("2019-02-30")
    @test_throws RepeatedTimeError LocalDatetime("2018-11-04 01:30", "America/New_York")
    @test_throws SkippedTimeError LocalDatetime("2019-03-10 02:30", "America/New_York")
    @test UTCDatetime(SubString("x20190304", 2)) === day
    summer = LocalDatetime(7,4,2026,"America/New_York")
    @test isoString(nextClockChange(summer)) == "2026-11-01T01:00:00-05:00"
    @test isoString(previousClockChange(summer)) == "2026-03-08T03:00:00-04:00"
    @test nextClockChange(LocalDatetime(7,4,2026,"Asia/Tokyo")) === nothing
    @test previousClockChange(LocalDatetime(1,1,1800,"Asia/Tokyo")) === nothing
    @test occursin(r"^\d+\.\d+\.\d+$", libraryVersion()) && occursin(r"^\d{4}[a-z]$", timeZoneVersion())
    @test lastLeapSecond() >= DateCoords(12,31,2016)
end
@testset "Lengths in text" begin
    @test string(TAIRelDatetime("3d 4h ± 5 minutes")) == string(TAIRelDatetime(d=3,h=4,p=1,u=5))
    for text in ("90 min", "1.5 hours", "1:30", "PT1H30M", "1h 30m")
        @test TAIRelDatetime(text) === TAIRelDatetime(h=1,m=30)
    end
    @test RelCalCoords("-P1Y2M3DT4H") === RelCalCoords(y=-1,m=-2,d=-3,h=-4) && RelCalCoords("1 month NDONM") === RelCalCoords(m=1,eom=NDONM)
    for bad in ("", "5", "1 month", "4h 3d", "3d\0")
        @test try TAIRelDatetime(bad); false catch e; e isa InvalidDatetimeError && e.code == 0x0003 end
    end
    @test_throws InvalidDatetimeError RelCalCoords("1 month 1 year")
    @test_throws DateRangeError TAIRelDatetime("99999999999999 days")
end
@testset "Other counts of time" begin
    t = UTCDatetime(y=2019,m=7,d=23,h=14,min=30,s=15,ns=250000000)
    @test toUnix(t) === 1563892215 && toUnix(t, :millisecond) === 1563892215250 && toUnix(LocalDatetime(t, "Asia/Tokyo")) == toUnix(t)
    @test all(unit -> fromUnix(toUnix(t, unit), unit) === t, (:millisecond, :microsecond, :nanosecond)) && fromUnix(1563892215.25) === t
    @test fromUnix(-1, :millisecond) === UTCDatetime(y=1969,m=12,d=31,h=23,min=59,s=59,ns=999000000) && toUnix(fromUnix(-1, :millisecond)) == -1
    @test fromUnix(0) === UTCDatetime(Dates.unix2datetime(0)) && fromUnix(0, p=:day).precision == 3
    @test_throws ArgumentError toUnix(t, :day)
    @test_throws DateRangeError toUnix(UTCDatetime(y=5000), :nanosecond)
    @test_throws DateRangeError fromUnix(typemax(Int64))
    @test toJulianDate(UTCDatetime(y=2000,h=12)) === 2451545.0 && fromJulianDate(2458687.9166666665) === UTCDatetime(y=2019,m=7,d=23,h=10)
    @test fromJulianDate(2451545, 0.25) === UTCDatetime(y=2000,h=18) && fromJulianDate(2451545) === UTCDatetime(y=2000,h=12)
    @test_throws DateRangeError fromJulianDate(1e30)
    @test_throws ArgumentError fromJulianDate(NaN)
    @test toGps(t) === (week = 2063, seconds = 225033.25) && fromGps(2063, 225033.25) === t && fromGps(0, 604800) === fromGps(1)
end
@testset "Rounding" begin
    t = LocalDatetime(8,16,2019,"America/New_York",h=10,min=7,s=30)
    @test roundTo(t, :minute, 15) === LocalDatetime(8,16,2019,"America/New_York",h=10,min=15) && roundDown(t, :day) === LocalDatetime(8,16,2019,"America/New_York")
    @test roundUp(t, :month, 3) === LocalDatetime(10,1,2019,"America/New_York") && roundDown(UTCDatetime(t), 5) === UTCDatetime(y=2019)
    @test_throws InvalidDatetimeError roundTo(t, :minute, 7)
    @test_throws InvalidDatetimeError roundTo(t, :decade)
    @test zoneAbbreviation(t) == "EDT" && zoneAbbreviation(LocalDatetime(1,1,2019,"America/New_York")) == "EST"
end
@testset "Uncertain times together" begin
    a, b = UTCDatetime(y=2019,m=7,d=23,h=10,p=1,u=10), UTCDatetime(y=2019,m=7,d=23,h=10,min=15,p=1,u=10)
    @test commonRange(a, b) === (earliest = UTCDatetime(y=2019,m=7,d=23,h=10,min=5), latest = UTCDatetime(y=2019,m=7,d=23,h=10,min=10))
    @test commonRange(a, UTCDatetime(y=2020)) === nothing && commonRange(a, b, UTCDatetime(y=2019,m=7,d=23,h=10,min=11)) === nothing
    @test commonRange(LocalDatetime(b, "America/New_York"), a).earliest === LocalDatetime(7,23,2019,"America/New_York",h=6,min=5)
    @test commonRange(a, LocalDatetime(b, "America/New_York")) === commonRange(a, b)
    @test probabilityBefore(a, b) === 0.96875 && probabilityBefore(LocalDatetime(b, "Asia/Tokyo"), a) === 0.03125 && probabilityBefore(a, UTCDatetime(y=2020)) === 1.0
end
@testset "Arrays" begin
    times = [UTCDatetime(y=2019,m=7,d=d) for d in 1:3]
    @test times .+ TAIRelDatetime(h=1) == [UTCDatetime(y=2019,m=7,d=d,h=1) for d in 1:3]
    @test translate.(LocalDatetime.(times, "UTC"), tz="Asia/Tokyo")[1] == times[1] |> x -> LocalDatetime(x, "Asia/Tokyo")
    @test (times .- times[1]) == [TAIRelDatetime(d=d) for d in 0:2]
    @test (times .< times[3]) == [true, true, false]
end
@testset "Dates" begin
    t = UTCDatetime(y=2019,m=7,d=23,h=10,min=5,s=3,ns=123456789)
    @test Dates.DateTime(t) == Dates.DateTime(2019,7,23,10,5,3,123)
    @test UTCDatetime(Dates.DateTime(2019,7,23,10,5,3,123)) == UTCDatetime(y=2019,m=7,d=23,h=10,min=5,s=3,ns=123000000)
    @test string(UTCDatetime(Dates.Date(2019,7,23))) == "23-Jul-2019 UTC" # The whole day
    @test LocalDatetime(Dates.DateTime(2019,7,23,10), "America/New_York") == LocalDatetime(7,23,2019,"America/New_York",h=10)
    @test Dates.Date(DateCoords(9,2,1752,calendar=:britain)) == Dates.Date(1752,9,13)
    @test DateCoords(Dates.Date(2019,7,23)) == DateCoords(7,23,2019)
    @test_throws ArgumentError UTCDatetime(Dates.DateTime(1500))
    @test_throws ArgumentError Dates.DateTime(UTCDatetime(y=2016,m=12,d=31,h=23,min=59,s=60))
    @test TAIRelDatetime(Dates.Hour(36)) === TAIRelDatetime(d=1,h=12)
    @test TAIRelDatetime(Dates.Week(2)) === TAIRelDatetime(d=14)
    @test RelCalCoords(Dates.Month(14)) === RelCalCoords(y=1,m=2)
    @test (Dates.year(t), Dates.month(t), Dates.day(t), Dates.hour(t), Dates.minute(t), Dates.second(t)) == (2019,7,23,10,5,3)
    @test Dates.year(UTCDatetime(gy=-4,y=-540_000_000)) == -4_540_000_000
    @test Dates.dayofweek(t) == Dates.dayofweek(Dates.Date(2019,7,23)) && Dates.dayofyear(t) == 204
    @test (dayname(t), monthname(t)) == ("Tuesday", "July")
    @test adjust(t) === t # With Dates, which has the same name
    clock = Dates.datetime2unix(Dates.DateTime(now(UTCDatetime)))
    @test abs(clock - time()) < 5
    @test timeZoneName(now(LocalDatetime, "Asia/Tokyo")) == "Asia/Tokyo"
end
end
