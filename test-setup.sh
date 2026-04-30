#!/bin/bash
IP="192.168.56.10"

echo "=== NGINX Test Suite ==="
echo ""

echo "1. Testing Basic Virtual Hosts:"
echo -n "   site1.local: "
curl -s -H "Host: site1.local" http://$IP | grep -q "Site 1" && echo "✓ OK" || echo "✗ FAIL"
echo -n "   site2.local: "
curl -s -H "Host: site2.local" http://$IP | grep -q "Site 2" && echo "✓ OK" || echo "✗ FAIL"
echo ""

echo "2. Testing Endpoints (configs ready):"
echo -n "   proxy.demo: "
curl -s -H "Host: proxy.demo" http://$IP | head -1
echo -n "   lb.demo: "
curl -s -H "Host: lb.demo" http://$IP | head -1
echo -n "   security.demo: "
curl -s -H "Host: security.demo" http://$IP/login
echo ""

echo "3. Testing SSL (if configured):"
curl -sk -H "Host: secure.demo" https://$IP | grep -q "Site 1" && echo "   SSL: ✓ Working" || echo "   SSL: Not yet (needs certs in VM)"
echo ""

echo "=== Test Complete ==="
