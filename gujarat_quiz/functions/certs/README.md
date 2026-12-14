Apple root certificate for verifying App Store purchases.

Download it once before deploying functions (CI does this automatically):

    curl -sSfL -o functions/certs/AppleRootCA-G3.cer https://www.apple.com/certificateauthority/AppleRootCA-G3.cer
