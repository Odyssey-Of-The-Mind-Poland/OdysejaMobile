FROM ghcr.io/cirruslabs/flutter:3.44.0 AS build-env

# The newest published cirruslabs image is behind stable; switch the SDK to the pinned release.
ARG FLUTTER_VERSION=3.47.8
RUN git config --global --add safe.directory '*' \
 && git -C "$FLUTTER_ROOT" fetch --tags --depth 1 origin "refs/tags/${FLUTTER_VERSION}:refs/tags/${FLUTTER_VERSION}" \
 && git -C "$FLUTTER_ROOT" checkout -f "${FLUTTER_VERSION}" \
 && flutter precache --web \
 && flutter --version

WORKDIR /app
COPY . .
RUN sed -i '/^  config:$/,/^    enable-swift-package-manager: true$/d' pubspec.yaml \
 && flutter pub get
RUN flutter build web --no-tree-shake-icons

# Stage 2 - Create the run-time image
FROM nginx:1.27-alpine
ARG GIT_SHA=unknown
COPY --from=build-env /app/build/web /usr/share/nginx/html
RUN echo "${GIT_SHA}" > /usr/share/nginx/html/.last_build_id

COPY nginx.conf /etc/nginx/
EXPOSE 9080
CMD ["nginx", "-g", "daemon off;"]