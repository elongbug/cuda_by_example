/*
 * Copyright 1993-2010 NVIDIA Corporation.  All rights reserved.
 *
 * This code has been updated to use the CUDA Texture Object API
 * for compatibility with CUDA 12.0 and later.
 *
 */

#include "../common/book.h"
#include "../common/gpu_anim.h"

#define DIM      1024
#define MAX_TEMP 1.0f
#define MIN_TEMP 0.0001f
#define SPEED    0.25f

// Deprecated global texture references are removed.
// texture<float>  texConstSrc;
// texture<float>  texIn;
// texture<float>  texOut;

// this kernel takes in a 2-d array of floats
// it updates the value-of-interest by a scaled value based
// on itself and its nearest neighbors
__global__ void blend_kernel(float *dst, cudaTextureObject_t texIn, cudaTextureObject_t texOut, bool dstOut)
{
    // map from threadIdx/BlockIdx to pixel position
    int x      = threadIdx.x + blockIdx.x * blockDim.x;
    int y      = threadIdx.y + blockIdx.y * blockDim.y;
    int offset = x + y * blockDim.x * gridDim.x;

    int left  = offset - 1;
    int right = offset + 1;
    if (x == 0)
        left++;
    if (x == DIM - 1)
        right--;

    int top    = offset - DIM;
    int bottom = offset + DIM;
    if (y == 0)
        top += DIM;
    if (y == DIM - 1)
        bottom -= DIM;

    float t, l, c, r, b;
    // Use the new tex1D<float>() fetch function with texture objects
    if (dstOut) {
        t = tex1D<float>(texIn, top);
        l = tex1D<float>(texIn, left);
        c = tex1D<float>(texIn, offset);
        r = tex1D<float>(texIn, right);
        b = tex1D<float>(texIn, bottom);
    }
    else {
        t = tex1D<float>(texOut, top);
        l = tex1D<float>(texOut, left);
        c = tex1D<float>(texOut, offset);
        r = tex1D<float>(texOut, right);
        b = tex1D<float>(texOut, bottom);
    }
    dst[offset] = c + SPEED * (t + b + r + l - 4 * c);
}


__global__ void copy_const_kernel(float *iptr, cudaTextureObject_t texConstSrc)
{
    // map from threadIdx/BlockIdx to pixel position
    int x      = threadIdx.x + blockIdx.x * blockDim.x;
    int y      = threadIdx.y + blockIdx.y * blockDim.y;
    int offset = x + y * blockDim.x * gridDim.x;

    // Use the new tex1D<float>() fetch function
    float c = tex1D<float>(texConstSrc, offset);
    if (c != 0)
        iptr[offset] = c;
}

// globals needed by the update routine
struct DataBlock
{
    float *dev_inSrc;
    float *dev_outSrc;
    float *dev_constSrc;

    // Add texture object handles to the data structure
    cudaTextureObject_t texIn;
    cudaTextureObject_t texOut;
    cudaTextureObject_t texConstSrc;

    cudaEvent_t start, stop;
    float       totalTime;
    float       frames;
};

void anim_gpu(uchar4 *outputBitmap, DataBlock *d, int ticks)
{
    HANDLE_ERROR(cudaEventRecord(d->start, 0));
    dim3 blocks(DIM / 16, DIM / 16);
    dim3 threads(16, 16);

    volatile bool dstOut = true;
    for (int i = 0; i < 90; i++) {
        float *in, *out;
        if (dstOut) {
            in  = d->dev_inSrc;
            out = d->dev_outSrc;
        }
        else {
            out = d->dev_inSrc;
            in  = d->dev_outSrc;
        }
        // Pass the texture objects to the kernels
        copy_const_kernel<<<blocks, threads>>>(in, d->texConstSrc);
        blend_kernel<<<blocks, threads>>>(out, d->texIn, d->texOut, dstOut);
        dstOut = !dstOut;
    }
    float_to_color<<<blocks, threads>>>(outputBitmap, d->dev_inSrc);

    HANDLE_ERROR(cudaEventRecord(d->stop, 0));
    HANDLE_ERROR(cudaEventSynchronize(d->stop));
    float elapsedTime;
    HANDLE_ERROR(cudaEventElapsedTime(&elapsedTime, d->start, d->stop));
    d->totalTime += elapsedTime;
    ++d->frames;
    printf("Average Time per frame:  %3.1f ms\n", d->totalTime / d->frames);
}

// clean up memory allocated on the GPU
void anim_exit(DataBlock *d)
{
    // Destroy the texture objects to free resources
    HANDLE_ERROR(cudaDestroyTextureObject(d->texIn));
    HANDLE_ERROR(cudaDestroyTextureObject(d->texOut));
    HANDLE_ERROR(cudaDestroyTextureObject(d->texConstSrc));

    // cudaUnbindTexture is no longer needed
    HANDLE_ERROR(cudaFree(d->dev_inSrc));
    HANDLE_ERROR(cudaFree(d->dev_outSrc));
    HANDLE_ERROR(cudaFree(d->dev_constSrc));

    HANDLE_ERROR(cudaEventDestroy(d->start));
    HANDLE_ERROR(cudaEventDestroy(d->stop));
}


int main(void)
{
    DataBlock     data;
    GPUAnimBitmap bitmap(DIM, DIM, &data);
    data.totalTime = 0;
    data.frames    = 0;
    HANDLE_ERROR(cudaEventCreate(&data.start));
    HANDLE_ERROR(cudaEventCreate(&data.stop));

    // Correctly calculate the size for the float arrays
    int floatArraySize = DIM * DIM * sizeof(float);

    // Allocate memory using the correct float array size
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_inSrc, floatArraySize));
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_outSrc, floatArraySize));
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_constSrc, floatArraySize));

    // --- Texture Object Creation ---
    // 1. Define the resource description for our linear memory
    cudaResourceDesc resDesc;
    memset(&resDesc, 0, sizeof(resDesc));
    resDesc.resType                = cudaResourceTypeLinear;
    resDesc.res.linear.devPtr      = data.dev_constSrc;
    resDesc.res.linear.desc        = cudaCreateChannelDesc<float>();
    resDesc.res.linear.sizeInBytes = floatArraySize;

    // 2. Define the texture description (how to sample the texture)
    cudaTextureDesc texDesc;
    memset(&texDesc, 0, sizeof(texDesc));
    texDesc.readMode = cudaReadModeElementType;
    // Other properties like addressMode and filterMode can be set here if needed

    // 3. Create the texture objects for each buffer
    // This process replaces the old cudaBindTexture calls
    HANDLE_ERROR(cudaCreateTextureObject(&data.texConstSrc, &resDesc, &texDesc, NULL));

    resDesc.res.linear.devPtr = data.dev_inSrc;
    HANDLE_ERROR(cudaCreateTextureObject(&data.texIn, &resDesc, &texDesc, NULL));

    resDesc.res.linear.devPtr = data.dev_outSrc;
    HANDLE_ERROR(cudaCreateTextureObject(&data.texOut, &resDesc, &texDesc, NULL));

    // initialize the constant data
    float *temp = (float *)malloc(floatArraySize);
    for (int i = 0; i < DIM * DIM; i++) {
        temp[i] = 0;
        int x   = i % DIM;
        int y   = i / DIM;
        if ((x > 300) && (x < 600) && (y > 310) && (y < 601))
            temp[i] = MAX_TEMP;
    }
    temp[DIM * 100 + 100] = (MAX_TEMP + MIN_TEMP) / 2;
    temp[DIM * 700 + 100] = MIN_TEMP;
    temp[DIM * 300 + 300] = MIN_TEMP;
    temp[DIM * 200 + 700] = MIN_TEMP;
    for (int y = 800; y < 900; y++) {
        for (int x = 400; x < 500; x++) {
            temp[x + y * DIM] = MIN_TEMP;
        }
    }
    HANDLE_ERROR(cudaMemcpy(data.dev_constSrc, temp, floatArraySize, cudaMemcpyHostToDevice));

    // initialize the input data
    for (int y = 800; y < DIM; y++) {
        for (int x = 0; x < 200; x++) {
            temp[x + y * DIM] = MAX_TEMP;
        }
    }
    HANDLE_ERROR(cudaMemcpy(data.dev_inSrc, temp, floatArraySize, cudaMemcpyHostToDevice));
    free(temp);

    bitmap.anim_and_exit((void (*)(uchar4 *, void *, int))anim_gpu, (void (*)(void *))anim_exit);
}
