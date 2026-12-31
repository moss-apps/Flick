//! Seekable HTTP [`MediaSource`] for remote audio streaming.
//!
//! Issues block-granularity ranged GETs (~1 MiB). `seek` drops the buffer and
//! records the target offset; the next `read` issues `Range: bytes=N-` and
//! refills. Total length is resolved from `Content-Range` on the first ranged
//! response. All fields are `Sync` (no persistent reader handle), so the struct
//! is `Send + Sync` without a `Mutex`.

use std::collections::HashMap;
use std::io::{self, Read, Seek, SeekFrom};
use std::time::Duration;
use symphonia::core::io::MediaSource;

const BLOCK_SIZE: usize = 1024 * 1024; // 1 MiB

// ponytail: global timeouts so a stalled network can't pin the command thread.
fn http_agent(authenticated: bool) -> &'static ureq::Agent {
    static PUBLIC: std::sync::OnceLock<ureq::Agent> = std::sync::OnceLock::new();
    static AUTHENTICATED: std::sync::OnceLock<ureq::Agent> = std::sync::OnceLock::new();
    let agent = if authenticated {
        &AUTHENTICATED
    } else {
        &PUBLIC
    };
    agent.get_or_init(|| {
        ureq::AgentBuilder::new()
            .timeout_connect(Duration::from_secs(10))
            .timeout_read(Duration::from_secs(30))
            // Playback URLs can carry reusable credentials (including Subsonic
            // query auth). Never let a redirect forward them to another origin.
            .redirects(0)
            .build()
    })
}

// WebDAV and Jellyfin send credentials in headers. Subsonic sends its
// reusable hash and salt (`t` and `s`) in the query instead.
fn has_subsonic_auth(url: &str) -> bool {
    let Some((_, query)) = url.split_once('?') else {
        return false;
    };
    let mut keys = query.split('#').next().unwrap_or_default().split('&');
    keys.clone().any(|part| part.starts_with("t=")) && keys.any(|part| part.starts_with("s="))
}

/// Parse a strict `bytes <start>-<end>/<total>` Content-Range header.
fn parse_content_range(value: &str) -> Option<(u64, u64, u64)> {
    let spec = value.trim().strip_prefix("bytes ")?;
    let (range, total) = spec.split_once('/')?;
    if total == "*" {
        return None;
    }
    let (start, end) = range.split_once('-')?;
    let start = start.parse::<u64>().ok()?;
    let end = end.parse::<u64>().ok()?;
    let total = total.parse::<u64>().ok()?;
    Some((start, end, total))
}

pub struct HttpMediaSource {
    url: String,
    headers: HashMap<String, String>,
    authenticated: bool,
    pos: u64,
    len: Option<u64>,
    buf: Vec<u8>,
    buf_start: u64,
}

impl HttpMediaSource {
    pub fn new(url: String, headers: HashMap<String, String>) -> Self {
        let authenticated = !headers.is_empty() || has_subsonic_auth(&url);
        Self {
            url,
            headers,
            authenticated,
            pos: 0,
            len: None,
            buf: Vec::new(),
            buf_start: 0,
        }
    }

    fn ensure_buffered(&mut self) -> io::Result<()> {
        if !self.buf.is_empty()
            && self.pos >= self.buf_start
            && self.pos < self.buf_start + self.buf.len() as u64
        {
            return Ok(());
        }

        let end = self.pos + BLOCK_SIZE as u64 - 1;
        let mut req = http_agent(self.authenticated).get(&self.url);
        for (k, v) in &self.headers {
            req = req.set(k, v);
        }
        req = req.set("Range", &format!("bytes={}-{}", self.pos, end));

        let resp = req.call().map_err(|error| match error {
            ureq::Error::Status(status, _) => {
                io::Error::other(format!("HTTP GET failed (status {status})"))
            }
            // ureq's error text can include the complete URL and its query.
            ureq::Error::Transport(_) => io::Error::other("HTTP GET failed"),
        })?;

        let status = resp.status();
        if status != 206 {
            // A server that ignores Range can reply 200 with the whole file.
            // Never read that body into RAM: reject it before consuming bytes
            // and let playback fall back to a disk-staged original.
            let suffix = if status == 200 {
                "; byte ranges required"
            } else {
                ""
            };
            return Err(io::Error::other(format!(
                "HTTP GET failed (status {status}{suffix})"
            )));
        }
        let content_range = resp
            .header("Content-Range")
            .ok_or_else(|| io::Error::other("HTTP 206 response missing Content-Range"))?
            .to_string();
        let content_length = resp
            .header("Content-Length")
            .and_then(|s| s.parse::<u64>().ok());
        let (range_start, range_end, total) = parse_content_range(&content_range)
            .ok_or_else(|| io::Error::other("HTTP 206 response has invalid Content-Range"))?;
        if range_start != self.pos || range_end < range_start || range_end >= total {
            return Err(io::Error::other(
                "HTTP 206 response has unexpected Content-Range",
            ));
        }
        let expected = range_end - range_start + 1;
        if expected == 0 || expected > BLOCK_SIZE as u64 {
            return Err(io::Error::other(
                "HTTP 206 response exceeds range block bound",
            ));
        }
        if content_length.is_some_and(|length| length != expected) {
            return Err(io::Error::other(
                "HTTP Content-Length disagrees with Content-Range",
            ));
        }
        if self.len.is_some_and(|known| known != total) {
            return Err(io::Error::other(
                "HTTP resource length changed while reading",
            ));
        }

        self.buf_start = range_start;
        self.len = Some(total);
        self.buf.clear();
        // Hard cap the allocation even if a malicious or broken server keeps
        // sending past the declared range. Read one extra byte to detect it.
        let limit = expected.saturating_add(1);
        resp.into_reader().take(limit).read_to_end(&mut self.buf)?;
        if self.buf.len() as u64 != expected {
            self.buf.clear();
            return Err(io::Error::new(
                io::ErrorKind::UnexpectedEof,
                "HTTP range body was incomplete or oversized",
            ));
        }

        Ok(())
    }
}

impl Read for HttpMediaSource {
    fn read(&mut self, dst: &mut [u8]) -> io::Result<usize> {
        if dst.is_empty() {
            return Ok(0);
        }
        if let Some(len) = self.len {
            if self.pos >= len {
                return Ok(0);
            }
        }
        self.ensure_buffered()?;
        if self.buf.is_empty() {
            return Ok(0);
        }
        let offset_in_buf = (self.pos - self.buf_start) as usize;
        let available = &self.buf[offset_in_buf..];
        let n = available.len().min(dst.len());
        dst[..n].copy_from_slice(&available[..n]);
        self.pos += n as u64;
        Ok(n)
    }
}

impl Seek for HttpMediaSource {
    fn seek(&mut self, pos: SeekFrom) -> io::Result<u64> {
        let new_pos = match pos {
            SeekFrom::Start(n) => n as i64,
            SeekFrom::End(n) => self
                .len
                .map(|l| l as i64 + n)
                .ok_or_else(|| io::Error::new(io::ErrorKind::Unsupported, "length unknown"))?,
            SeekFrom::Current(n) => self.pos as i64 + n,
        };
        if new_pos < 0 {
            return Err(io::Error::new(io::ErrorKind::InvalidInput, "negative seek"));
        }
        self.pos = new_pos as u64;
        self.buf.clear();
        Ok(self.pos)
    }
}

impl MediaSource for HttpMediaSource {
    fn is_seekable(&self) -> bool {
        true
    }
    fn byte_len(&self) -> Option<u64> {
        self.len
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;
    use std::net::{TcpListener, TcpStream};
    use std::thread;

    // ponytail: in-process HTTP/1.1 server honoring Range; no ureq mock needed.
    fn spawn_server(data: &'static [u8]) -> String {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let addr = listener.local_addr().unwrap();
        let url = format!("http://{}/track", addr);
        thread::spawn(move || {
            for stream in listener.incoming() {
                let mut stream = stream.unwrap();
                serve_one(&mut stream, data);
            }
        });
        url
    }

    fn serve_one(stream: &mut TcpStream, data: &[u8]) {
        let mut buf = [0u8; 1024];
        let n = stream.read(&mut buf).unwrap_or(0);
        let req = String::from_utf8_lossy(&buf[..n]);
        let range = req
            .lines()
            .find(|l| l.to_ascii_lowercase().starts_with("range:"))
            .and_then(|l| l.split(':').nth(1))
            .map(|s| s.trim().to_string());

        let (status, headers, body_range) = match range.as_deref() {
            Some(r) if r.starts_with("bytes=") => {
                let spec = &r[6..];
                let (lo_s, hi_s) = spec.split_once('-').unwrap_or((spec, ""));
                let lo: usize = lo_s.parse().unwrap_or(0);
                let hi: usize = if hi_s.is_empty() {
                    data.len().saturating_sub(1)
                } else {
                    hi_s.parse().unwrap_or(data.len() - 1)
                };
                let hi = hi.min(data.len() - 1);
                (
                    "206 Partial Content",
                    format!(
                        "Content-Range: bytes {}-{}/{}\r\nContent-Length: {}\r\n",
                        lo,
                        hi,
                        data.len(),
                        hi - lo + 1
                    ),
                    lo..=hi,
                )
            }
            _ => (
                "200 OK",
                format!("Content-Length: {}\r\n", data.len()),
                0..=data.len() - 1,
            ),
        };
        let resp = format!(
            "HTTP/1.1 {}\r\n{}Accept-Ranges: bytes\r\nConnection: close\r\n\r\n",
            status, headers
        );
        stream.write_all(resp.as_bytes()).unwrap();
        stream.write_all(&data[body_range]).unwrap();
        stream.flush().unwrap();
    }

    #[test]
    fn sequential_read_and_len() {
        let data: Vec<u8> = (0..200_000u32).map(|i| (i % 251) as u8).collect();
        let data_box: &'static [u8] = Box::leak(data.into_boxed_slice());
        let url = spawn_server(data_box);
        let mut src = HttpMediaSource::new(url, HashMap::new());

        let mut got = [0u8; 4096];
        let mut total = 0usize;
        loop {
            let n = src.read(&mut got).unwrap();
            if n == 0 {
                break;
            }
            assert_eq!(&got[..n], &data_box[total..total + n]);
            total += n;
        }
        assert_eq!(total, data_box.len());
        assert_eq!(src.byte_len(), Some(data_box.len() as u64));
        assert!(src.is_seekable());
    }

    #[test]
    fn seek_then_read() {
        let data: Vec<u8> = (0..150_000u32).map(|i| (i % 251) as u8).collect();
        let data_box: &'static [u8] = Box::leak(data.into_boxed_slice());
        let url = spawn_server(data_box);
        let mut src = HttpMediaSource::new(url, HashMap::new());

        src.seek(SeekFrom::Start(70_000)).unwrap();
        let mut got = [0u8; 1024];
        let n = src.read(&mut got).unwrap();
        assert_eq!(n, 1024);
        assert_eq!(&got[..n], &data_box[70_000..71_024]);

        // Seek back to start.
        src.seek(SeekFrom::Start(0)).unwrap();
        let n = src.read(&mut got).unwrap();
        assert_eq!(&got[..n], &data_box[0..1024]);
    }

    #[test]
    fn ignored_range_response_is_rejected_without_reading_body() {
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let url = format!("http://{}/track", listener.local_addr().unwrap());
        let handle = thread::spawn(move || {
            let (mut stream, _) = listener.accept().unwrap();
            let mut buf = [0u8; 1024];
            stream.read(&mut buf).unwrap();
            // A huge declared body that would exhaust memory if read_to_end
            // were still used. The client must reject the status immediately.
            write!(
                stream,
                "HTTP/1.1 200 OK\r\nContent-Length: 4000000000\r\nConnection: close\r\n\r\n"
            )
            .unwrap();
            let _ = stream.write_all(b"not-read");
        });
        let mut src = HttpMediaSource::new(url, HashMap::new());
        let error = src.read(&mut [0; 16]).unwrap_err();
        handle.join().unwrap();
        assert!(error.to_string().contains("byte ranges required"));
        assert!(src.buf.is_empty());
    }

    #[test]
    fn malformed_content_range_and_oversized_body_are_rejected() {
        for response in [
            "HTTP/1.1 206 Partial Content\r\nContent-Range: bytes 0-3/*\r\nContent-Length: 4\r\nConnection: close\r\n\r\nabcd",
            "HTTP/1.1 206 Partial Content\r\nContent-Range: bytes 5-8/20\r\nContent-Length: 4\r\nConnection: close\r\n\r\nabcd",
            "HTTP/1.1 206 Partial Content\r\nContent-Range: bytes 0-9/20\r\nContent-Length: 9\r\nConnection: close\r\n\r\n0123456789",
            "HTTP/1.1 206 Partial Content\r\nContent-Range: bytes 0-1/2\r\nContent-Length: 1\r\nConnection: close\r\n\r\nx",
        ] {
            let listener = TcpListener::bind("127.0.0.1:0").unwrap();
            let url = format!("http://{}/track", listener.local_addr().unwrap());
            let response = response.to_string();
            let handle = thread::spawn(move || {
                let (mut stream, _) = listener.accept().unwrap();
                let mut buf = [0u8; 1024];
                stream.read(&mut buf).unwrap();
                stream.write_all(response.as_bytes()).unwrap();
            });
            let mut src = HttpMediaSource::new(url, HashMap::new());
            assert!(src.read(&mut [0; 16]).is_err());
            handle.join().unwrap();
        }
    }

    #[test]
    fn authenticated_requests_stop_at_redirects() {
        for (query, headers) in [
            (
                "",
                HashMap::from([("Authorization".into(), "Bearer test-session".into())]),
            ),
            ("?u=demo&t=test-hash&s=test-salt", HashMap::new()),
        ] {
            let origin = TcpListener::bind("127.0.0.1:0").unwrap();
            let target = TcpListener::bind("127.0.0.1:0").unwrap();
            target.set_nonblocking(true).unwrap();
            let url = format!("http://{}/track{query}", origin.local_addr().unwrap());
            let location = format!("http://{}/track", target.local_addr().unwrap());
            let response = thread::spawn(move || {
                let (mut stream, _) = origin.accept().unwrap();
                let mut request = [0; 1024];
                stream.read(&mut request).unwrap();
                write!(
                    stream,
                    "HTTP/1.1 302 Found\r\nLocation: {location}\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
                )
                .unwrap();
            });

            let mut source = HttpMediaSource::new(url, headers);
            let error = source.read(&mut [0; 16]).unwrap_err();
            response.join().unwrap();
            assert_eq!(error.to_string(), "HTTP GET failed (status 302)");
            assert_eq!(
                target.accept().unwrap_err().kind(),
                io::ErrorKind::WouldBlock
            );
        }
    }
}
