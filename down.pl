my $last = "";
foreach $fname (@ARGV){
    open(IN,$fname) or die;
    if ( $fname =~ m/([^\/\\]+).md$/ ){
        my $title = $1;
        if ( $title !~ /^\./ ) {
            print "## $title\n\n";
        }
    }
    while ( <IN> ){
        s/^#+/##$&/gs;
        if ( length($last) > 1 ) {
            if ( /^---*\s*$/ ) {
                print "#### $last";
                $last = "";
                next;
            }
            if ( /^===*\s*$/ ){
                print "### $last";
                $last = "";
                next;
            }
        }
        print $last;
        $last = $_;
    }
    print $last;
    close(IN)
}
