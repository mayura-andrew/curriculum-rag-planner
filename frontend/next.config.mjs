/** @type {import('next').NextConfig} */
/*const nextConfig = {
  // Allow your network IP address to load React and Tailwind chunks in development
  allowedDevOrigins: [
    '10.30.14.185',
    'localhost:3000',
    '127.0.0.1:3000',
    '10.30.14.185:3000'
  ],
  reactStrictMode: true,
};

export default nextConfig;*/

/** @type {import('next').NextConfig} */
/*const nextConfig = {
  allowedDevOrigins: [
    '10.30.54.77',
    '10.30.14.185',
    'localhost'
  ],
  reactStrictMode: true,
};

export default nextConfig;*/

/** @type {import('next').NextConfig} */
/*const nextConfig = {
  allowedDevOrigins: [
    '192.168.43.46',
    '10.30.54.77',
    '10.30.14.185',
    'localhost'
  ],
  reactStrictMode: true,
};

export default nextConfig;*/

/** @type {import('next').NextConfig} */
/*const nextConfig = {
  allowedDevOrigins: [
    '192.168.8.117',
    '192.168.43.46',
    '10.30.54.77',
    '10.30.14.185',
    'localhost',
    '127.0.0.1'
  ],
  reactStrictMode: true,
};

export default nextConfig;*/

/** @type {import('next').NextConfig} */
/*const nextConfig = {
  allowedDevOrigins: [
    'localhost:3000',
    '127.0.0.1:3000',
    '10.30.5.126:3000',
    '10.30.5.126',
  ],
};

export default nextConfig; */

/** @type {import('next').NextConfig} */
/*const nextConfig = {
  allowedDevOrigins: [
    'localhost:3000',
    '127.0.0.1:3000',
    '10.30.54.14:3000',
    '10.30.54.14',
  ],
};

export default nextConfig;*/

/** @type {import('next').NextConfig} */
const nextConfig = {
  // Allow local and network hosts in development to prevent CORS / cross-origin blocking
  allowedDevOrigins: [
    'localhost:3000',
    '127.0.0.1:3000',
    '192.168.43.46',
    '192.168.43.46:3000',
    '192.168.8.117:3000',
    '192.168.8.117',
    '10.30.54.14:3000',
    '10.30.54.14',
    '10.30.5.126:3000',
    '10.30.5.126',
    '10.30.54.77:3000',
    '10.30.54.77',
    '10.30.54.28:3000',
    '10.30.54.28',
    '10.30.137,191:3000',
    '10.30.137.191',
    '10.30.54.191:3000',
    '10.30.54.191',
    '172.31.99.150',
    '172.31.99.150:3000',
    '169.254.10.98',
    '169.254.10.98:3000',
    '172.20.10.6',
    '172.20.10.6:3000',
    '10.30.137.192',
    '10.30.137.192:3000',
    '10.30.1.217',
    '10.30.1.217:3000',
  ],
  reactStrictMode: true,
  // Static export (out/): plain HTML/JS served by Apache from public_html, no Node.js app needed.
  output: 'export',
  // /login -> login/index.html so Apache serves every page without rewrite rules.
  trailingSlash: true,
  // Avoid sharp/native image binaries on CloudLinux shared hosting.
  images: { unoptimized: true },
};

export default nextConfig;
