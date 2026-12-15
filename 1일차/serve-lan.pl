use strict; use warnings;
use IO::Socket::INET;
my $port = shift || 8080;
my $root = shift or die "usage: serve-lan.pl PORT ROOT\n";
my %files = (
  '/'             => ['index.html',   'text/html; charset=utf-8'],
  '/index.html'   => ['index.html',   'text/html; charset=utf-8'],
  '/three.min.js' => ['three.min.js', 'application/javascript; charset=utf-8'],
);
my $srv = IO::Socket::INET->new(LocalAddr=>'0.0.0.0', LocalPort=>$port, Proto=>'tcp', Listen=>20, ReuseAddr=>1)
  or die "cannot bind: $!\n";
$| = 1; print "serving $root on 0.0.0.0:$port\n";
$SIG{CHLD} = 'IGNORE';
while (my $c = $srv->accept) {
  my $pid = fork();
  if (defined $pid && $pid == 0) {
    $srv->close;
    local $SIG{ALRM} = sub { exit 0 }; alarm 5;
    my $line = <$c> // ''; 
    while (my $h = <$c>) { last if $h =~ /^\r?\n$/ }
    my ($m, $p) = $line =~ m{^(GET|HEAD)\s+(\S+)};
    $p //= ''; $p =~ s/[?#].*//;
    if ($m && $files{$p}) {
      my ($f, $ct) = @{$files{$p}};
      open(my $fh, '<:raw', "$root/$f") or do { print $c "HTTP/1.1 500 Error\r\nConnection: close\r\n\r\n"; exit 0 };
      local $/; my $body = <$fh>; close $fh;
      print $c "HTTP/1.1 200 OK\r\nContent-Type: $ct\r\nContent-Length: ".length($body)."\r\nCache-Control: no-cache\r\nConnection: close\r\n\r\n";
      print $c $body if $m eq 'GET';
    } else {
      print $c "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
    }
    close $c; exit 0;
  }
  $c->close;
}
