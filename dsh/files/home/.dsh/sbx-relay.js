// Relay the sandbox's published port to the loopback-bound dsh web server.
//
// `dsh web` only binds 127.0.0.1 (it deliberately refuses 0.0.0.0), while the
// sandbox runtime forwards a published host port to the sandbox's external
// addresses. This relay listens on those addresses and pipes every connection
// to the loopback listener, so the host-side published port reaches the UI.
const net = require("net");
const os = require("os");

const PORT = 3080;
const UPSTREAM = { host: "127.0.0.1", port: PORT };

function isLinkLocal(address) {
  return address.startsWith("fe80:") || address.startsWith("169.254.");
}

function relay(client) {
  const upstream = net.connect(UPSTREAM);
  client.pipe(upstream);
  upstream.pipe(client);
  const close = () => {
    client.destroy();
    upstream.destroy();
  };
  client.on("error", close);
  upstream.on("error", close);
}

const addresses = new Set();
for (const ifaces of Object.values(os.networkInterfaces())) {
  for (const iface of ifaces || []) {
    if (!iface.internal && !isLinkLocal(iface.address)) addresses.add(iface.address);
  }
}

if (addresses.size === 0) {
  console.error("dsh-relay: no external interface found, nothing to relay");
  process.exit(1);
}

for (const address of addresses) {
  net
    .createServer(relay)
    .listen(PORT, address, () => console.log(`dsh-relay: listening on ${address}:${PORT}`))
    .on("error", (error) => console.error(`dsh-relay: failed on ${address}:${PORT}: ${error.message}`));
}
