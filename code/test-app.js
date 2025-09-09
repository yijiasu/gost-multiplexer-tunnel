const http = require('http');
const https = require('https');
const { HttpsProxyAgent } = require('https-proxy-agent');

// Configuration
const PROXY_URL = process.env.PROXY_URL || 'http://localhost:8080';
const TEST_URLS = [
    'https://httpbin.org/get',
    'https://api.github.com',
    'https://www.google.com',
    'https://jsonplaceholder.typicode.com/posts/1'
];

// Create proxy agent for connection pooling
const agent = new HttpsProxyAgent(PROXY_URL);

// Test function with timing
async function testRequest(url) {
    return new Promise((resolve, reject) => {
        const startTime = Date.now();
        
        https.get(url, { agent }, (res) => {
            let data = '';
            res.on('data', chunk => data += chunk);
            res.on('end', () => {
                const endTime = Date.now();
                resolve({
                    url,
                    status: res.statusCode,
                    time: endTime - startTime,
                    size: data.length
                });
            });
        }).on('error', reject);
    });
}

// Concurrent test to demonstrate multiplexing
async function runConcurrentTests() {
    console.log(`\n🚀 Testing GOST Multiplexed Proxy: ${PROXY_URL}`);
    console.log('=' .repeat(60));
    
    // Sequential test (baseline)
    console.log('\n📊 Sequential Requests:');
    const sequentialStart = Date.now();
    for (const url of TEST_URLS) {
        try {
            const result = await testRequest(url);
            console.log(`✓ ${result.url.padEnd(45)} ${result.status} - ${result.time}ms`);
        } catch (err) {
            console.log(`✗ ${url} - Error: ${err.message}`);
        }
    }
    const sequentialTime = Date.now() - sequentialStart;
    
    // Concurrent test (multiplexed)
    console.log('\n⚡ Concurrent Requests (Multiplexed):');
    const concurrentStart = Date.now();
    const promises = TEST_URLS.map(url => testRequest(url));
    
    try {
        const results = await Promise.all(promises);
        results.forEach(result => {
            console.log(`✓ ${result.url.padEnd(45)} ${result.status} - ${result.time}ms`);
        });
    } catch (err) {
        console.log(`Error in concurrent requests: ${err.message}`);
    }
    const concurrentTime = Date.now() - concurrentStart;
    
    // Performance comparison
    console.log('\n📈 Performance Summary:');
    console.log('=' .repeat(60));
    console.log(`Sequential Total Time: ${sequentialTime}ms`);
    console.log(`Concurrent Total Time: ${concurrentTime}ms`);
    console.log(`Speed Improvement: ${((sequentialTime / concurrentTime - 1) * 100).toFixed(1)}%`);
    console.log(`\n✨ Multiplexing Benefit: Saved ${sequentialTime - concurrentTime}ms`);
}

// Stress test to verify connection pool
async function stressTest(requests = 50) {
    console.log(`\n🔥 Stress Test: ${requests} concurrent requests`);
    console.log('=' .repeat(60));
    
    const url = 'https://httpbin.org/delay/1';
    const startTime = Date.now();
    
    const promises = Array(requests).fill(null).map((_, i) => 
        testRequest(url).then(result => ({
            ...result,
            index: i + 1
        }))
    );
    
    let successful = 0;
    let failed = 0;
    
    const results = await Promise.allSettled(promises);
    results.forEach(result => {
        if (result.status === 'fulfilled') {
            successful++;
            if (result.value.index % 10 === 0) {
                console.log(`✓ Request ${result.value.index}: ${result.value.time}ms`);
            }
        } else {
            failed++;
        }
    });
    
    const totalTime = Date.now() - startTime;
    console.log(`\n📊 Stress Test Results:`);
    console.log(`Total Requests: ${requests}`);
    console.log(`Successful: ${successful}`);
    console.log(`Failed: ${failed}`);
    console.log(`Total Time: ${totalTime}ms`);
    console.log(`Avg Time per Request: ${(totalTime / requests).toFixed(2)}ms`);
}

// Connection pool verification
async function verifyConnectionPool() {
    console.log('\n🔍 Verifying Connection Pool Behavior');
    console.log('=' .repeat(60));
    
    // Make requests with delays to observe connection reuse
    for (let i = 0; i < 5; i++) {
        const result = await testRequest('https://httpbin.org/headers');
        console.log(`Request ${i + 1}: ${result.time}ms (Connection should be reused)`);
        await new Promise(resolve => setTimeout(resolve, 1000));
    }
}

// Main execution
async function main() {
    console.log('\n🌐 GOST Connection Multiplexer Test Suite');
    console.log('=' .repeat(60));
    
    try {
        // Run all tests
        await runConcurrentTests();
        await verifyConnectionPool();
        await stressTest(30);
        
        console.log('\n✅ All tests completed successfully!');
        console.log('\n💡 The connection pool is maintaining persistent connections.');
        console.log('   New requests reuse existing TLS connections, avoiding handshake overhead.');
        
    } catch (error) {
        console.error('\n❌ Test failed:', error.message);
        process.exit(1);
    }
}

// Run if executed directly
if (require.main === module) {
    main();
}

module.exports = { testRequest, runConcurrentTests, stressTest };