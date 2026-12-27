#!perl
use strict;
use warnings;

use lib 't/lib';
use Test::Email::Sender::Util;
use File::Spec ();
use File::Temp ();

use Test::More tests => 8;

my $tempdir = File::Temp::tempdir(CLEANUP => 1);
my $mbox    = File::Spec->catfile($tempdir, 'mbox');

use Email::Sender::Transport::Mbox;

my $message = readfile('t/messages/simple.msg');

my $sender = Email::Sender::Transport::Mbox->new({ filename => $mbox });

for (1..2) {
  my $result = $sender->send(
    join('', @$message),
    {
      to   => [ 'rjbs@example.com' ],
      from => 'rjbs@example.biz',
    },
  );

  isa_ok($result, 'Email::Sender::Success', "delivery result");
}

ok(-f $mbox, "$mbox exists now");

open my $fh, '<', $mbox or die "couldn't open $mbox to read: $!";
my $line = <$fh>;

like( $line, qr/^From rjbs\@example\.biz/, "added a From_ line" );

sub from_line_ok {
  my ($from, $expect, $desc) = @_;

  my $file = File::Spec->catfile(File::Temp::tempdir(CLEANUP => 1), 'mbox');

  Email::Sender::Transport::Mbox->new({ filename => $file })->send(
    "Subject: test\n\nbody\n",
    { to => [ 'rjbs@example.com' ], from => $from },
  );

  open my $mbox_fh, '<:raw', $file or die "couldn't open $file to read: $!";
  my $content = do { local $/; <$mbox_fh> };

  like(
    $content,
    qr/\AFrom \Q$expect\E  [^\r\n]+\nSubject: test\n/,
    "one From_ line: $desc",
  );
}

from_line_ok('a@example.biz',              'a@example.biz',            'plain sender');
from_line_ok("a\@example.biz\nX-Bad: 1",   'a@example.biz X-Bad: 1',   'LF in sender');
from_line_ok("a\@example.biz\rX-Bad: 1",   'a@example.biz X-Bad: 1',   'CR in sender');
from_line_ok("a\@example.biz\r\n\r\nBody", 'a@example.biz Body',       'blank line in sender');
