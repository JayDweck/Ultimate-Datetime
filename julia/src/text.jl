# Replace ASCII characters with superscripts to express exponents
function superscript(z::String)
    asc = "-0123456789"
    sup = "⁻⁰¹²³⁴⁵⁶⁷⁸⁹"
    y = Array{String}(undef,12)
    y[1] = z
    ind = nextind(sup,0)
    for i = 1:length(asc)
        y[i+1] = replace(y[i], asc[i] => sup[ind])
        ind = nextind(sup, ind)
    end
    return y[12]
end
# Beautify string representations of dates and times by levering Unicode
function beautify(inputString::String)
    # The C routine formats exponents as 10^-15.
    # Julia supports Unicode, so reformat exponents as 10⁻¹⁵
    # Find the first exponent field
    # The C routine alwyas provides a minimum of 2 digits for the exponent
    #  Delete leading 0's
    #  First handle 10^0i
    tmpbuf = replace(inputString, "^0" => "^")
    #  Now handle 10^-0i
    buf = replace(tmpbuf, "^-0" => "^-")
    #  Now handle 10^0i
    ind = something(findnext(isequal('^'), buf, 1),0)
    if (ind != 0)
        # Extract the exponent string
        # The exponent is either followed by a blank or is at the end of the string
        expend = something(findnext(isequal(' '), buf, ind),0)
        if (expend == 0)
            expend = length(buf)
        end
        expstr = buf[ind+1:expend]
        # Create the replacement string
        repexp = superscript(expstr)
        # Replace the exponent string
        y = replace(buf, "^"*expstr => repexp, count=1)
        # Search for a second exponent field (i.e., for the uncertainty)
        ind2 = something(findnext(isequal('^'), buf, ind + 1),0)
        if (ind2 != 0)
            expend2 = length(buf) # Second exponent ends at the end of the string
            expstr2 = buf[ind2 + 1:expend2]
            repexp2 = superscript(expstr2)
            z = replace(y, "^"*expstr2 => repexp2)
            # The C routine precedes the uncertainty with +/-.
            # Julia supports Unicode, so replace with ±
            # This replacement must be done after the expoents are replaced, since if it is done
            #   before the superscripts, the logic for finding the exponents in the string will
            #   be flawed, since the unicode character ± occupies more than 1 byte.  For example,
            #   this means the last character is not located at len(buf).
            z = replace(z, "+/-" => "±")
            return z
        end
        # The C routine precedes the uncertainty with +/-.
        # Julia supports Unicode, so replace with ±
        y = replace(y, "+/-" => "±")
        return y
    end
    # The C routine precedes the uncertainty with +/-.
    # Julia supports Unicode, so replace with ±
    buf = replace(buf, "+/-" => "±")
    return buf
end
# Print datetime given the full range of elements
function showDatetime(m::Number, d::Number, y::Number; cal=0, gy=0, h=0,
    min=0, s=0, ns=0, as=0, f='w', p=99, u=0, tz="", bora=2)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringDatetime,UDTPath), Cstring,
                (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt32, UInt32, UInt32, UInt8, Int8, Int8, Cstring,
                UInt8, Ptr{UInt8}),
                gy, y, m, d, h, min, s, ns, as, cal, f, p, u, tz, bora, sbuf)
        return unsafe_string(buf)
    end
end
