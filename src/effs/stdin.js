// ezmcp.stdin: the JS lane's twin of stdin.c, and the same answer: up to
// `max` bytes from file descriptor 0 as one read returns them, empty at the
// end of input, or the errno. The read holds the whole program until there is
// input, and this lane keeps what a program writes to a pipe until it waits,
// so what is written so far goes out first (`io_sync`): a client that sends
// its next message only after a reply gets the reply.
// The braces keep the function names to this file, so in a program that holds
// two versions of this package neither copy's takes the place of the other's.
{
function ezmcp_stdin(max) {
  const sys = io_sys();
  const len = Math.min(max, 2147483647);
  const b = new Uint8Array(Math.max(len, 1));
  io_sync();
  const n = Number(sys.read(0, sys.ptr(b), len));
  return n < 0 ? io_fail(sys.errno()) : io_done(io_list(b, n));
}

io_eff(CID(ezmcp.stdin), ezmcp_stdin);
}
