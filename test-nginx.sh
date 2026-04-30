#!/bin/bash
# Helper script to test different configurations

IP="192.168.56.10"

echo "=== NGINX DevOps Interview Test Suite ==="
echo ""

echo "1. Testing Basic Virtual Hosts:"
echo "   site1.local:"
curl -s -H "Host: site1.local" http://$IP | grep -o "<h1>.*</h1>" || echo "    Failed"
echo "   site2.local:"
curl -s -H "Host: site2.local" http://$IP | grep -o "<h1>.*</h1>" || echo "    Failed"
echo ""

echo "2. Testing Reverse Proxy (requires backend on port 5000):"
echo "   proxy.demo:"
curl -s -H "Host: proxy.demo" http://$IP/health
echo ""

echo "3. Testing Load Balancing (requires backends on 5001-5003):"
for i in {1..3}; do
    echo "   Request $i:"
    curl -s -H "Host: lb.demo" http://$IP | head -1
done
echo ""

echo "4. Testing SSL (self-signed):"
curl -sk -H "Host: secure.demo" https://$IP | grep -o "<h1>.*</h1>" || echo "   SSL endpoint not configured yet"
echo ""

echo "5. Testing Rate Limiting:"
echo "   First 3 requests should work, then rate limited:"
for i in {1..5}; do
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" -H "Host: security.demo" http://$IP/login)
    echo "   Request $i: HTTP $STATUS"
done
echo ""

echo "=== Test Complete ==="
