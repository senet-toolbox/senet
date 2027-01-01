// What the Quickstart sets up: the server's settings and its type.
const Config = struct {
    port: u16 = 8080,
    max: usize = 1024,
    max_body_size: usize = 1024 * 1024,
};
const Server = reverb.Server(Config);

//SAMPLE
