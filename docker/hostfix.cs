using System;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading;

class HostFix {
    // Latin-1 maps bytes 1:1, so request bodies pass through unchanged.
    static readonly Encoding Raw = Encoding.GetEncoding(28591);

    static void Pump(TcpClient src, TcpClient dst, bool fix) {
        var buf = new byte[65536];
        try {
            var from = src.GetStream();
            var to = dst.GetStream();
            int n;
            while ((n = from.Read(buf, 0, buf.Length)) > 0) {
                var data = Raw.GetString(buf, 0, n);
                if (fix) data = data.Replace("\r\nHost: localhost\r\n", "\r\nHost: localhost:49052\r\n");
                var bytes = Raw.GetBytes(data);
                to.Write(bytes, 0, bytes.Length);
            }
        } catch (Exception) { }
        src.Close();
        dst.Close();
    }

    static void Main() {
        var listener = new TcpListener(IPAddress.Loopback, 49050);
        listener.Start();
        while (true) {
            var client = listener.AcceptTcpClient();
            var agent = new TcpClient("127.0.0.1", 49052);
            new Thread(() => Pump(client, agent, true)).Start();
            new Thread(() => Pump(agent, client, false)).Start();
        }
    }
}
