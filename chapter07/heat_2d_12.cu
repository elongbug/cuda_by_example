/*
 * Copyright 1993-2010 NVIDIA Corporation.  All rights reserved.
 *
 * This code has been updated to use the CUDA Texture Object API
 * for compatibility with CUDA 12.0 and later.
 *
 */


#include "../common/book.h"
#include "../common/cpu_anim.h"
#include "cuda.h"

#define DIM      1024
#define PI       3.1415926535897932f
#define MAX_TEMP 1.0f
#define MIN_TEMP 0.0001f
#define SPEED    0.25f

// The global texture references have been removed.
// They will be replaced by cudaTextureObject_t handles
// managed within the DataBlock struct.

__global__ void blend_kernel(float *dst, cudaTextureObject_t texIn, cudaTextureObject_t texOut, bool dstOut)
{
    // map from threadIdx/BlockIdx to pixel position
    int x      = threadIdx.x + blockIdx.x * blockDim.x;
    int y      = threadIdx.y + blockIdx.y * blockDim.y;
    int offset = x + y * blockDim.x * gridDim.x;

    float t, l, c, r, b;
    // Use the new tex2D<float>() fetch function with texture objects
    if (dstOut) {
        t = tex2D<float>(texIn, x, y - 1);
        l = tex2D<float>(texIn, x - 1, y);
        c = tex2D<float>(texIn, x, y);
        r = tex2D<float>(texIn, x + 1, y);
        b = tex2D<float>(texIn, x, y + 1);
    }
    else {
        t = tex2D<float>(texOut, x, y - 1);
        l = tex2D<float>(texOut, x - 1, y);
        c = tex2D<float>(texOut, x, y);
        r = tex2D<float>(texOut, x + 1, y);
        b = tex2D<float>(texOut, x, y + 1);
    }
    dst[offset] = c + SPEED * (t + b + r + l - 4 * c);
}

// Kernels now take texture objects as arguments
__global__ void copy_const_kernel(float *iptr, cudaTextureObject_t texConstSrc)
{
    // map from threadIdx/BlockIdx to pixel position
    int x      = threadIdx.x + blockIdx.x * blockDim.x;
    int y      = threadIdx.y + blockIdx.y * blockDim.y;
    int offset = x + y * blockDim.x * gridDim.x;

    // Use the new tex2D<float>() fetch function
    float c = tex2D<float>(texConstSrc, x, y);
    if (c != 0)
        iptr[offset] = c;
}

// globals needed by the update routine
struct DataBlock
{
    unsigned char *output_bitmap;
    float         *dev_inSrc;
    float         *dev_outSrc;
    float         *dev_constSrc;
    CPUAnimBitmap *bitmap;

    // Add texture objects to the data structure
    cudaTextureObject_t texIn;
    cudaTextureObject_t texOut;
    cudaTextureObject_t texConstSrc;

    cudaEvent_t start, stop;
    float       totalTime;
    float       frames;
};

void anim_gpu(DataBlock *d, int ticks)
{
    HANDLE_ERROR(cudaEventRecord(d->start, 0));
    dim3           blocks(DIM / 16, DIM / 16);
    dim3           threads(16, 16);
    CPUAnimBitmap *bitmap = d->bitmap;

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
    float_to_color<<<blocks, threads>>>(d->output_bitmap, d->dev_inSrc);

    HANDLE_ERROR(cudaMemcpy(bitmap->get_ptr(), d->output_bitmap, bitmap->image_size(), cudaMemcpyDeviceToHost));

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
    HANDLE_ERROR(cudaFree(d->output_bitmap));


    HANDLE_ERROR(cudaEventDestroy(d->start));
    HANDLE_ERROR(cudaEventDestroy(d->stop));
}


int main(void)
{
    DataBlock     data;
    CPUAnimBitmap bitmap(DIM, DIM, &data);
    data.bitmap    = &bitmap;
    data.totalTime = 0;
    data.frames    = 0;
    HANDLE_ERROR(cudaEventCreate(&data.start));
    HANDLE_ERROR(cudaEventCreate(&data.stop));

    int imageSize = bitmap.image_size();
    // Correctly calculate the size for the float arrays
    int floatArraySize = DIM * DIM * sizeof(float);

    HANDLE_ERROR(cudaMalloc((void **)&data.output_bitmap, imageSize));

    // Allocate memory using the correct float array size
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_inSrc, floatArraySize));
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_outSrc, floatArraySize));
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_constSrc, floatArraySize));

    // --- Texture Object Creation ---
    // 1. Define the resource description for our 2D pitched linear memory
    cudaResourceDesc resDesc;
    memset(&resDesc, 0, sizeof(resDesc));
    resDesc.resType                  = cudaResourceTypePitch2D;
    resDesc.res.pitch2D.devPtr       = data.dev_constSrc;
    resDesc.res.pitch2D.desc         = cudaCreateChannelDesc<float>();
    resDesc.res.pitch2D.width        = DIM;
    resDesc.res.pitch2D.height       = DIM;
    resDesc.res.pitch2D.pitchInBytes = DIM * sizeof(float);

    // 2. Define the texture description (how to sample the texture)
    cudaTextureDesc texDesc;
    memset(&texDesc, 0, sizeof(texDesc));
    texDesc.addressMode[0]   = cudaAddressModeClamp;
    texDesc.addressMode[1]   = cudaAddressModeClamp;
    texDesc.filterMode       = cudaFilterModeLinear; // Or cudaFilterModePoint
    texDesc.readMode         = cudaReadModeElementType;
    texDesc.normalizedCoords = 0;

    // 3. Create the texture objects
    // cudaBindTexture2D is replaced by this setup
    HANDLE_ERROR(cudaCreateTextureObject(&data.texConstSrc, &resDesc, &texDesc, NULL));

    resDesc.res.pitch2D.devPtr = data.dev_inSrc;
    HANDLE_ERROR(cudaCreateTextureObject(&data.texIn, &resDesc, &texDesc, NULL));

    resDesc.res.pitch2D.devPtr = data.dev_outSrc;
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

    bitmap.anim_and_exit((void (*)(void *, int))anim_gpu, (void (*)(void *))anim_exit);
}
